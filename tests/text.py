import sys,gi,cairo
gi.require_version('Pango','1.0');gi.require_version('PangoCairo','1.0')
from gi.repository import Pango,PangoCairo
out,aa,theme,hint=sys.argv[1:5]
W,H=560,330
s=cairo.ImageSurface(cairo.FORMAT_RGB24,W,H);c=cairo.Context(s)
bg,fg=((1,1,1),(.13,.13,.13)) if theme=='light' else ((.14,.14,.15),(.93,.93,.93))
c.set_source_rgb(*bg);c.paint();c.set_source_rgb(*fg)
fo=cairo.FontOptions();fo.set_antialias(cairo.ANTIALIAS_GRAY if aa=='gray' else cairo.ANTIALIAS_SUBPIXEL);fo.set_subpixel_order(cairo.SUBPIXEL_ORDER_RGB)
fo.set_hint_style(cairo.HINT_STYLE_SLIGHT if hint=='slight' else cairo.HINT_STYLE_NONE);fo.set_hint_metrics(cairo.HINT_METRICS_ON if hint=='slight' else cairo.HINT_METRICS_OFF)
y=8
for f,t in [('Adwaita Sans 10','Files  Edit  View  Preferences  illumination 0123456789'),('Adwaita Sans Bold 10','Settings  Appearance  Millimeter minimum'),('Noto Sans 10','The quick brown fox jumps over the lazy dog; million'),('Noto Sans Mono 10','for (int i = 0; i < num; i++) { fill(mm); }'),('Liberation Sans 10','SparkleShare is available for Linux, Windows and Mac'),('Liberation Sans 12','The application comes with a recent changes window'),('DejaVu Sans 10','Applications  Places  System Tools  Universal'),('Noto Serif 11','Hamburgefonstiv illuminates minimum willingly'),('Fira Sans 11','Hamburgefonstiv illuminates minimum willingly'),('Noto Sans 9','small print: 9 point, terms and conditions apply'),('Noto Sans Italic 10','Oblique and italic text should stay smooth')]:
    l=PangoCairo.create_layout(c);ctx=l.get_context();PangoCairo.context_set_resolution(ctx,96);PangoCairo.context_set_font_options(ctx,fo)
    ctx.set_round_glyph_positions(hint=='slight')
    l.set_font_description(Pango.FontDescription(f));l.set_text(t,-1);l.context_changed();c.move_to(10,y);PangoCairo.show_layout(c,l);y+=l.get_pixel_size()[1]+8
s.write_to_png(out)
