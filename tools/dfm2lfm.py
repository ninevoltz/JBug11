#!/usr/bin/env python3
"""Convert Borland *legacy* binary DFM (Delphi 1-4 numeric-tag TPF0, possibly
resource-stream wrapped) to Lazarus text LFM.

Grammar (Delphi 1-4 TFiler):
  root := object  ; object := cls name prop* $00 childobject* $00
  prop := name tag value
Empirical tag table:
  00 int16 | 01 record(tag+value until $00) | 02 int8 | 03 int16 | 04 int32
  06 string(len8, FF->len32) | 07 ident | 09 True | 0A blob(int32+data)
  0B set(names until $00) | 0C list(entries name+tag+value until $00)
  05/08/0F/10 unknown -> raise with offset (extend as seen)
Usage: dfm2lfm.py in.dfm out.lfm
"""
import struct, sys

# Delphi-designer properties with no LCL equivalent (LFM loader would abort)
DROP_PROPS = {'DesignSize', 'DesignRectangle', 'OldCreateOrder', 'OnShortCut'}

class Cur:
    def __init__(self, buf):
        self.b = buf; self.p = 0
    def byte(self):
        v = self.b[self.p]; self.p += 1; return v
    def take(self, n):
        v = self.b[self.p:self.p+n]; self.p += n; return v
    def eof(self):
        return self.p >= len(self.b)

def rd_name(c):
    n = c.byte()
    if n == 0: return None
    return c.take(n).decode('latin-1')

def rd_str(c):
    n = c.byte()
    if n == 0xFF:
        n = struct.unpack('<i', c.take(4))[0]
    return c.take(n).decode('latin-1')

def quote_lfm(s: str) -> str:
    out = []; chunk = []
    def flush():
        if chunk:
            out.append("'" + ''.join(chunk).replace("'", "''") + "'")
            chunk.clear()
    for ch in s:
        o = ord(ch)
        if o in (13, 10, 9):
            # real line breaks are legal inside LFM quoted strings only as #nn
            flush(); out.append('#%d' % o)
        elif 32 <= o < 127:
            chunk.append(ch)
        elif o == 39:
            chunk.append("'")
        else:
            chunk.append(ch)   # latin-1 printable-ish passes through as-is
    flush()
    return ''.join(out) if out else "''"

def rd_value(c, t, pname=''):
    if t == 0x00: return ('raw', str(struct.unpack('<h', c.take(2))[0]))
    if t == 0x01:
        fields = []
        while True:
            tt = c.byte()
            if tt == 0: break
            fields.append(rd_value(c, tt, pname))
        return ('record', fields)
    if t == 0x02: return ('raw', str(struct.unpack('<b', c.take(1))[0]))
    if t == 0x03: return ('raw', str(struct.unpack('<h', c.take(2))[0]))
    if t == 0x04: return ('raw', str(struct.unpack('<i', c.take(4))[0]))
    if t == 0x05:   # single real? (guess)
        return ('raw', '%g' % struct.unpack('<f', c.take(4))[0])
    if t == 0x06: return ('str', quote_lfm(rd_str(c)))
    if t == 0x07: return ('id', rd_name(c))
    if t == 0x08: return ('raw', 'False')
    if t == 0x09: return ('raw', 'True')
    if t == 0x0A:
        n = struct.unpack('<i', c.take(4))[0]
        return ('hex', c.take(n).hex())
    if t == 0x0B:
        items = []
        while True:
            nm = rd_name(c)
            if nm is None: break
            items.append(nm)
        return ('set', items)
    if t == 0x0C:
        items = []
        while True:
            save = c.p
            nm = rd_name(c)
            if nm is None: break
            tt = c.byte()
            items.append((nm, rd_value(c, tt, nm)))
        return ('list', items)
    if t == 0x0E:   # property collection: [01 item-props 00]... 00
        items = []
        while True:
            m = c.byte()
            if m == 0: break
            if m != 1: raise ValueError('bad collection item marker %02X at %d' % (m, c.p-1))
            item = []
            while True:
                nm = rd_name(c)
                if nm is None: break
                tt = c.byte()
                item.append((nm, rd_value(c, tt, nm)))
            items.append(item)
        return ('collprop', items)
    if t == 0x0F:   # collection [ ... ]: objects until $00 name
        objs = []
        while True:
            save = c.p
            nm = rd_name(c)
            if nm is None: break
            c.p = save
            objs.append(rd_object(c, 0, anon=True))
        return ('coll', objs)
    raise ValueError('unknown tag 0x%02X at prop %r offset %d' % (t, pname, c.p-1))

def emit(pname, kind, payload, depth, out):
    pad = '  ' * depth
    if kind == 'set':
        out.append(pad + '%s = [%s]' % (pname, ', '.join(payload)))
    elif kind == 'hex':
        out.append(pad + '%s = {%s}' % (pname, payload))
    elif kind == 'record':
        # old TSize/TPoint records: emit positional ints, LFM rarely needs these
        out.append(pad + '%s = (%s)' % (pname, ', '.join(str(v) for k, v in payload)))
    elif kind == 'list':
        out.append(pad + '%s = (' % pname)
        for nm, (k, v) in payload:
            if nm == 'Add' and k == 'str':
                out.append(pad + '  ' + v)
            elif nm == 'Add' and k == 'hex':
                out.append(pad + '  {%s}' % v)
            else:
                emit('%s.%s' % (pname, nm) if nm != 'Add' else pname, k, v, depth + 1, out)
        out.append(pad + ')')
    elif kind == 'coll':
        out.append(pad + '%s = [' % pname)
        for o in payload:
            out.extend(o)
        out.append(pad + ']')
    elif kind == 'collprop':
        out.append(pad + '%s = <' % pname)
        for item in payload:
            out.append(pad + '  item')
            for nm, (k, v) in item:
                emit(nm, k, v, depth + 2, out)
            out.append(pad + '  end')
        out.append(pad + '>')
    elif kind == 'id':
        if pname.startswith('On') or pname.startswith('On'):
            out.append(pad + '%s = @%s' % (pname, payload))
        else:
            out.append(pad + '%s = %s' % (pname, payload))
    elif kind == 'str':
        out.append(pad + '%s = %s' % (pname, payload))
    else:
        out.append(pad + '%s = %s' % (pname, payload))

def rd_object(c, depth, anon=False):
    if anon:
        cls = rd_name(c); name = rd_name(c)
        line = '  ' * depth + 'object' + ((' %s' % name) if name else '') + ': %s' % cls
    else:
        cls = rd_name(c); name = rd_name(c)
        line = '  ' * depth + 'object %s: %s' % (name or 'Anonymous', cls)
    out = [line]
    while True:
        nm = rd_name(c)
        if nm is None: break
        t = c.byte()
        if nm in DROP_PROPS:
            rd_value(c, t, nm)   # consume, drop
            continue
        kind, payload = rd_value(c, t, nm)
        emit(nm, kind, payload, depth + 1, out)
    # child object list: objects until a $00 closes it
    while True:
        if c.eof(): break
        if c.b[c.p] == 0:
            c.p += 1
            break
        out.extend(rd_object(c, depth + 1))
    out.append('  ' * depth + 'end')
    return out

def main():
    src, dst = sys.argv[1], sys.argv[2]
    buf = open(src, 'rb').read()
    idx = buf.find(b'TPF0')
    if idx < 0:
        if buf.lstrip()[:6] == b'object':
            open(dst, 'w').write(buf.decode('latin-1'))   # already text
            return
        sys.exit('%s: no TPF0 signature' % src)
    c = Cur(buf[idx+4:])
    lines = rd_object(c, 0)
    if not c.eof():
        raise ValueError('trailing %d bytes after root object (pos %d): %r'
                         % (len(c.b)-c.p, c.p, c.b[c.p:c.p+16]))
    open(dst, 'w').write('\n'.join(lines) + '\n')

if __name__ == '__main__':
    main()
