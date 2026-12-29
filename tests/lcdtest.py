# lcdtest.py OUTPREFIX : renders scenes through GSK, writes PNGs, prints statistics
import gi,sys
gi.require_version('Gtk','4.0');gi.require_version('Gsk','4.0')
from gi.repository import Gtk,Gsk,GLib,Graphene,Gdk,Pango
out=sys.argv[1]; Gtk.init()
w=Gtk.Window(); l=Gtk.Label(label='x'); w.set_child(l); w.set_default_size(400,120); w.present()
W,H=400,120
R=lambda *a: Graphene.Rect().init(*a)
def C(s): c=Gdk.RGBA(); c.parse(s); return c
def scene(name):
    s=Gtk.Snapshot(); dark=name=='dark'
    if name!='transparent': s.append_color(C('#222226' if dark else 'white'),R(0,0,W,H))
    fg=C('white' if dark else 'black')
    if name=='colored': fg=C('#1c71d8')
    if name=='halfalpha': fg=C('rgba(0,0,0,0.5)')
    if name=='opacity': s.push_opacity(.5)
    if name=='rotated': s.translate(Graphene.Point().init(0,20)); s.rotate(5)
    if name=='scaled': s.scale(1.5,1.5)
    if name=='rounded':
        rr=Gsk.RoundedRect(); rr.init_from_rect(R(12,2,300,100),12); s.push_rounded_clip(rr)
    if name=='blurmask': s.push_mask(Gsk.MaskMode.ALPHA); s.append_color(C('rgba(0,0,0,.7)'),R(0,0,W,H)); s.pop()
    for i,(f,t) in enumerate([('Adwaita Sans 10','Hamburgefonstiv illumination minimum'),('Noto Sans 10','The quick brown fox jumps over'),('Noto Sans Mono 10','for (i = 0; i < num; i++)'),('Liberation Sans Bold 12','Liberation Sans lllll WAVE')]):
        y=l.create_pango_layout(t); y.set_font_description(Pango.FontDescription(f)); s.save(); s.translate(Graphene.Point().init(10,5+26*i)); s.append_layout(y,fg); s.restore()
    if name in('opacity','rounded','blurmask'): s.pop()
    return s.to_node()
def go():
    r=w.get_native().get_renderer()
    for n in ['light','dark','colored','halfalpha','scaled','rounded','opacity','blurmask','rotated']:
        t=r.render_texture(scene(n),R(0,0,W,H)); t.save_to_png(f'{out}-{n}.png')
        d=Gdk.TextureDownloader.new(t); d.set_format(Gdk.MemoryFormat.R8G8B8A8_PREMULTIPLIED); b,st=d.download_bytes(); b=b.get_data()
        ink=col=0; bad=0; tot=[0,0,0]; bg=b[0:3] if n!='rounded' else bytes([255]*3)
        for i in range(0,len(b),4):
            p=b[i:i+4]
            if p[3]!=255: bad+=1
            dd=[abs(p[k]-bg[k]) for k in range(3)]
            if max(dd)>6:
                ink+=1; col+=max(dd)-min(dd)>12
                for k in range(3): tot[k]+=dd[k]
        print(f'{type(r).__name__:15s} {n:9s} ink={ink} coloured={col} nonopaque={bad} rgbsum={tot}',flush=True)
    loop.quit()
loop=GLib.MainLoop(); GLib.timeout_add(900,go); loop.run()
