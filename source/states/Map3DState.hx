package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextBorderStyle;
import haxe.ds.Vector;
import openfl.Lib;
import openfl.geom.Rectangle;
import map.MapComponents;
import states.AlisonDialogueSubState;
import vs7a.SpeechBridge;
/**
 * VS 7°A · Colegio del Alba. Escenario original inspirado en el video de Maxi.
 * Un solo archivo para HaxeFlixel 6.x. Unidades de juego en metros.
 * Motor de renderizado 3D mejorado: color real de 24 bits, texturas 128x128 con mipmaps,
 * iluminación cromática (sol cálido / cielo frío), oclusión de contacto, luces cálidas
 * nocturnas, cielo procedural con nubes y sol/luna, niebla exponencial suave, bloom y viñeta.
 * Tab alterna puntos de vista. H muestra todos los controles.
 * Las distancias y conexiones son de diseño; la cámara arranca en primera persona.
 */
class Map3DState extends FlxState {
    static inline var RENDER_W:Int = 640; // 480 o 384 para reducir el trabajo por fotograma.
    static inline var IMAGE_HZ:Int = 120;
    var scene:SchoolScene;
    var walker:SchoolWalker;
    var painter:SchoolPainter;
    var screen:FlxSprite;
    var hud:FlxText;
    var dialogueHint:FlxText;
    var sourceRect:Rectangle;
    var oldMouse:Bool;
    var lastMouseX:Float = 0;
    var lastMouseY:Float = 0;
    var dragging:Bool = false;
    var accumulator:Float = 0;
    var help:Bool = false;
    var shot:Int = 0;

    private var componentes:MapComponents;
    public var alisonSpeech:SpeechBridge = new SpeechBridge();

private function crearComponentesMapa():Void {
    componentes = new MapComponents([
        {nombre: "Mochila"},
        {nombre: "Cuaderno"}
    ]);
    add(componentes);
}

public function mostrarMensaje(remitente:String, texto:String):Bool {
    return componentes != null
        && componentes.avisos.mensaje(remitente, texto);
}

public function mostrarLogro(id:String, titulo:String, detalle:String = ""):Bool {
    return componentes != null
        && componentes.avisos.logro(id, titulo, detalle);
}

    override public function create():Void {
        super.create();
        oldMouse = FlxG.mouse.visible;
        FlxG.mouse.visible = false;
        scene = new SchoolScene();
        walker = new SchoolWalker(scene);
        var w = Std.int(Math.max(160, Math.min(RENDER_W, FlxG.width)));
        var h = Std.int(Math.max(90, Math.round(w * FlxG.height / FlxG.width)));
        painter = new SchoolPainter(scene, w, h);
        screen = new FlxSprite();
        screen.makeGraphic(w, h, 0xFFB1C6DB, true);
        screen.scale.set(FlxG.width / w, FlxG.height / h);
        screen.updateHitbox();
        screen.screenCenter();
        screen.scrollFactor.set(0, 0);
        screen.antialiasing = true;
        add(screen);
        crearComponentesMapa();

        sourceRect = new Rectangle(0, 0, w, h);

        hud = new FlxText(12, 10, FlxG.width - 24, "", 14);
        hud.scrollFactor.set(0, 0);
        hud.setBorderStyle(FlxTextBorderStyle.OUTLINE, 0xFF182C3D, 1);
        hud.visible = false;
        add(hud);

        dialogueHint = new FlxText(12, FlxG.height - 32, FlxG.width - 24, "V · Conversar con Alison", 16);
        dialogueHint.setBorderStyle(FlxTextBorderStyle.OUTLINE, 0xFF182C3D, 1);
        dialogueHint.scrollFactor.set(0, 0);
        add(dialogueHint);

        showFrame();
    } // fin de create()

    private function showFrame():Void {
        painter.render(
            walker.viewX(),
            walker.eye(),
            walker.viewZ(),
            walker.yaw,
            walker.pitch,
            walker.fov,
            walker.roll()
        );

        screen.pixels.setVector(sourceRect, painter.pixels);
        screen.dirty = true;
    } // fin de showFrame()

    override public function update(elapsed:Float):Void {
        super.update(elapsed);
        var dt = Math.min(0.06, Math.max(0, elapsed));
        var held = FlxG.keys.pressed;
        var tap = FlxG.keys.justPressed;
        var redraw = false;
        if (tap.V) {
            openSubState(new AlisonDialogueSubState("alison_intro", function(message:String) {
                mostrarMensaje("Alison", message);
            }, alisonSpeech));
            return;
        }
        if (tap.TAB || tap.R) {
            shot = tap.R ? 0 : (shot + 1) % 6;
            walker.place(shot);
            redraw = true;
        }
        if (tap.N) {
            painter.setNight(!painter.night);
            redraw = true;
        }
        if (tap.H) {
            help = !help;
            hud.visible = help;
        }
        var turn = (held.E || held.RIGHT ? 1 : 0) - (held.Q || held.LEFT ? 1 : 0);
        var tilt = (held.UP ? 1 : 0) - (held.DOWN ? 1 : 0);
        var zoom = (held.X ? 1 : 0) - (held.Z ? 1 : 0);
        walker.yaw += turn * 1.65 * dt;
        walker.pitch += tilt * 1.12 * dt;
        walker.fov = SchoolMath.limit(walker.fov + zoom * dt * 38, 42, 82);
        var mx = Lib.current.stage.mouseX;
        var my = Lib.current.stage.mouseY;
        if (FlxG.mouse.pressed && dragging) {
            walker.yaw += (mx - lastMouseX) * 0.004;
            walker.pitch -= (my - lastMouseY) * 0.004;
        }
        dragging = FlxG.mouse.pressed;
        lastMouseX = mx;
        lastMouseY = my;
        walker.pitch = SchoolMath.limit(walker.pitch, -1.26, 1.16);
        walker.advance((held.W ? 1 : 0) - (held.S ? 1 : 0),
            (held.D ? 1 : 0) - (held.A ? 1 : 0), held.SHIFT, tap.SPACE, dt);
        if (help) hud.text = "WASD  caminar     Shift  correr     Espacio  saltar\n"
            + "Arrastrar el mouse o usar flechas para mirar     Q/E  girar\n"
            + "Z/X  zoom     Tab  cambiar encuadre     N  día/noche     R  inicio     V  hablar con Alison     H  ocultar";
        accumulator += elapsed;
        if (redraw || accumulator >= 1.0 / IMAGE_HZ) {
            accumulator %= 1.0 / IMAGE_HZ;
            if (redraw || painter.viewChanged(walker)) showFrame();
        }
    }

    override public function destroy():Void {
        FlxG.mouse.visible = oldMouse;
        super.destroy();
    }
}

private class SchoolMath {
    public static inline function limit(x:Float, low:Float, high:Float):Float {
        return x < low ? low : (x > high ? high : x);
    }
    public static inline function clamp255(x:Int):Int {
        return x < 0 ? 0 : (x > 255 ? 255 : x);
    }
    public static inline function mix(a:Float, b:Float, t:Float):Float {
        return a + (b - a) * t;
    }
    public static inline function smoothstep(edge0:Float, edge1:Float, x:Float):Float {
        var t = limit((x - edge0) / (edge1 - edge0), 0.0, 1.0);
        return t * t * (3.0 - 2.0 * t);
    }
    // Mezcla segura de canales RGB888 sin desbordamiento de Int32; k entre 0 y 256.
    public static inline function glaze256(a:Int, b:Int, k:Int):Int {
        var m = 256 - k;
        var r = ((((a >> 16) & 255) * m) + (((b >> 16) & 255) * k)) >> 8;
        var g = ((((a >> 8) & 255) * m) + (((b >> 8) & 255) * k)) >> 8;
        var bl = (((a & 255) * m) + ((b & 255) * k)) >> 8;
        return 0xFF000000 | (r << 16) | (g << 8) | bl;
    }
    // Multiplicación cromática rápida de color RGB888 por ganancias >= 0 (256 = 1.0).
    public static inline function shadeRGB(col:Int, mr:Int, mg:Int, mb:Int):Int {
        if (mr < 0) mr = 0;
        if (mg < 0) mg = 0;
        if (mb < 0) mb = 0;
        var r = (((col >> 16) & 255) * mr) >> 8;
        var g = (((col >> 8) & 255) * mg) >> 8;
        var b = ((col & 255) * mb) >> 8;
        if (r > 255) r = 255;
        if (g > 255) g = 255;
        if (b > 255) b = 255;
        return 0xFF000000 | (r << 16) | (g << 8) | b;
    }
    public static inline function rgb(r:Int, g:Int, b:Int):Int {
        return (r << 16) | (g << 8) | b;
    }
    public static function tint(a:Int, b:Int, t:Float):Int {
        t = limit(t, 0, 1);
        return rgb(
            Std.int(mix((a >> 16) & 255, (b >> 16) & 255, t)),
            Std.int(mix((a >> 8) & 255, (b >> 8) & 255, t)),
            Std.int(mix(a & 255, b & 255, t))
        );
    }
    // Ruido determinista, idéntico al volver a entrar al estado.
    public static inline function noise(x:Int, y:Int):Float {
        var n = (x * 761 + y * 337 + x * y * 13) & 65535;
        n = ((n ^ (n >> 7)) * 25173 + 13849) & 65535;
        return (n ^ (n >> 9)) / 65535.0;
    }
    // Ruido suave periódico para nubes y variaciones orgánicas.
    public static function valueNoise(x:Float, y:Float):Float {
        var ix = Math.floor(x);
        var iy = Math.floor(y);
        var fx = x - ix;
        var fy = y - iy;
        var sx = fx * fx * (3.0 - 2.0 * fx);
        var sy = fy * fy * (3.0 - 2.0 * fy);
        var a = noise(ix, iy);
        var b = noise(ix + 1, iy);
        var c = noise(ix, iy + 1);
        var d = noise(ix + 1, iy + 1);
        return mix(mix(a, b, sx), mix(c, d, sx), sy);
    }
}

private class SchoolPoint {
    public var x:Float;
    public var y:Float;
    public var z:Float;
    public function new(x:Float, y:Float, z:Float) {
        this.x = x; this.y = y; this.z = z;
    }
}

private class SchoolBounds {
    public var x0:Float; public var y0:Float; public var z0:Float;
    public var x1:Float; public var y1:Float; public var z1:Float;
    public function new(x0:Float,y0:Float,z0:Float,x1:Float,y1:Float,z1:Float) {
        this.x0=x0; this.y0=y0; this.z0=z0; this.x1=x1; this.y1=y1; this.z1=z1;
    }
    public inline function overlaps(x:Float, z:Float, r:Float):Bool {
        return x+r > x0 && x-r < x1 && z+r > z0 && z-r < z1;
    }
    // Todos los rayos de luz de esta escena van hacia -X, +Y y -Z.
    public inline function casts(x:Float,y:Float,z:Float,ix:Float,iy:Float,iz:Float):Bool {
        var first = Math.max((x1-x)*ix, Math.max((y0-y)*iy, (z1-z)*iz));
        var last = Math.min((x0-x)*ix, Math.min((y1-y)*iy, (z0-z)*iz));
        return last > Math.max(0.04,first) && first < 50.0;
    }
}

private class SchoolFace {
    public var p:Array<SchoolPoint>;
    public var m:Int;
    public var cx:Float; public var cy:Float; public var cz:Float;
    public var nx:Float; public var ny:Float; public var nz:Float;
    public var us:Float; public var vs:Float;
    public var lu:Int = 1; public var lv:Int = 1;
    // Canales cromáticos de luz horneada:
    // sunVis = visibilidad solar filtrada (0..1)
    // skyAO  = oclusión ambiental / cielo (0..1)
    // lampE  = iluminación cálida de lámparas cercanas (0..1)
    public var sunVis:Vector<Float>;
    public var skyAO:Vector<Float>;
    public var lampE:Vector<Float>;
    public var doubleSided:Bool;
    public var width:Float; public var height:Float;
    public function new(a:SchoolPoint,b:SchoolPoint,c:SchoolPoint,d:SchoolPoint,
            material:Int, repeatU:Float, repeatV:Float, both:Bool) {
        p=[a,b,c,d]; m=material; doubleSided=both;
        cx=(a.x+b.x+c.x+d.x)*0.25; cy=(a.y+b.y+c.y+d.y)*0.25; cz=(a.z+b.z+c.z+d.z)*0.25;
        var ux=b.x-a.x; var uy=b.y-a.y; var uz=b.z-a.z;
        var vx=d.x-a.x; var vy=d.y-a.y; var vz=d.z-a.z;
        width=Math.sqrt(ux*ux+uy*uy+uz*uz); height=Math.sqrt(vx*vx+vy*vy+vz*vz);
        nx=uy*vz-uz*vy; ny=uz*vx-ux*vz; nz=ux*vy-uy*vx;
        var mag=Math.max(0.000001,Math.sqrt(nx*nx+ny*ny+nz*nz));
        nx/=mag; ny/=mag; nz/=mag;
        us=repeatU>0 ? width/repeatU : 1;
        vs=repeatV>0 ? height/repeatV : 1;
    }
}

// Cada material es un motivo procedural de 128x128 en color real de 24 bits.
// Los mipmaps eliminan el aliasing y suavizan juntas y vetas a distancia.
private class SchoolPaint {
    public static inline var SIZE:Int = 128;
    public static inline var BRICK:Int=0;
    public static inline var TILE:Int=1;
    public static inline var PLASTER:Int=2;
    public static inline var RAIL:Int=3;
    public static inline var DARK:Int=4;
    public static inline var TIMBER:Int=5;
    public static inline var CEILING:Int=6;
    public static inline var GLASS:Int=7;
    public static inline var TACTILE:Int=8;
    public static inline var COURT:Int=9;
    public static inline var LINE:Int=10;
    public static inline var DOOR:Int=11;
    public static inline var ROOF:Int=12;
    public static inline var LAMP:Int=13;
    public static inline var TABLE:Int=14;
    public static inline var MURAL:Int=15;
    public static inline var BOARD:Int=16;
    public static inline var LEAF:Int=17;
    public static inline var BARK:Int=18;
    public static inline var EARTH:Int=19;
    public static inline var AZURE:Int=20;
    public static inline var OCHRE:Int=21;
    public static inline var SEAT:Int=22;
    public static inline var CONCRETE:Int=23;
    public static inline var PARAPET:Int=24;
    public static inline var WASH:Int=25;
    public static inline var PANE:Int=26;
    public static inline var GRASS:Int=27;
    public static inline var FAR_HILL:Int=28;
    public static inline var NEAR_HILL:Int=29;
    public static inline var COUNT:Int=30;

    public var levels:Array<Vector<Int>> = [];
    // Metros cubiertos por un motivo; cero estira la ilustración sobre la cara.
    public static function period(mat:Int):Float {
        return switch (mat) {
            case 0: 0.72;
            case 1: 1.16;
            case 6: 2.40;
            case 8: 0.32;
            case 12: 2.20;
            case 27, 28, 29: 6.0;
            case 15, 16, 17, 7, 26: 0.0;
            default: 1.60;
        };
    }
    public function new(mat:Int) {
        var raw = new Vector<Int>(SIZE * SIZE);
        if (mat == LEAF) paintCrown(raw);
        else for (y in 0...SIZE) for (x in 0...SIZE) raw[y * SIZE + x] = pattern(mat, x, y);
        var side = SIZE;
        while (side >= 1) {
            var packed = new Vector<Int>(side * side);
            for (i in 0...packed.length) {
                packed[i] = raw[i];
            }
            levels.push(packed);
            if (side == 1) break;
            var next = side >> 1;
            var small = new Vector<Int>(next * next);
            for (y in 0...next) for (x in 0...next) {
                var idx = (y * 2) * side + x * 2;
                var n = 0; var r = 0; var g = 0; var b = 0;
                for (j in 0...4) {
                    var c = raw[idx + (j & 1) + (j >> 1) * side];
                    if (c < 0) continue;
                    n++; r += (c >> 16) & 255; g += (c >> 8) & 255; b += c & 255;
                }
                small[y * next + x] = n < 2 ? -1 : SchoolMath.rgb(Std.int(r / n), Std.int(g / n), Std.int(b / n));
            }
            raw = small; side = next;
        }
    }
    // Superposición de pequeñas copas con volumen, contraluz y silueta recortada en alta definición.
    static function paintCrown(raw:Vector<Int>):Void {
        var cx:Array<Float> = []; var cy:Array<Float> = []; var rad:Array<Float> = [];
        for (j in 0...22) {
            var angle = j * 2.39996;
            var r = j == 0 ? 0.0 : (j < 10 ? 0.56 : (j < 17 ? 0.33 : 0.19));
            cx.push(Math.cos(angle) * r + 0.06 * (SchoolMath.noise(j, 8) - 0.5));
            cy.push(Math.sin(angle) * r * 0.87 + 0.075 * (SchoolMath.noise(2, j) - 0.5));
            rad.push(0.32 + 0.14 * SchoolMath.noise(j, 17));
        }
        for (y in 0...SIZE) for (x in 0...SIZE) {
            var px = (x + 0.5) * 2 / SIZE - 1;
            var py = (y + 0.5) * 2 / SIZE - 1;
            var ripple = 0.045 * Math.sin(px * 34 + 2.2 * Math.sin(py * 21))
                + 0.035 * Math.sin(py * 47 + px * 19)
                + 0.018 * Math.sin(px * 73 - py * 61);
            var highest = -2.0; var light = 0.0; var rim = 0.0;
            for (j in 0...22) {
                var nx = (px - cx[j]) / rad[j];
                var ny = (py - cy[j]) / (rad[j] * 0.87);
                var disk = 1 - nx * nx - ny * ny + ripple;
                if (disk <= 0) continue;
                var nz = Math.sqrt(disk);
                var depth = nz * rad[j] + (1 - Math.abs(cx[j]) - Math.abs(cy[j])) * 0.12;
                if (depth > highest) {
                    highest = depth;
                    light = 0.36 + 0.34 * ny - 0.22 * nx + 0.18 * nz + 0.13 * py;
                    rim = SchoolMath.limit(1.0 - nz * 2.2, 0.0, 1.0) * Math.max(0.0, ny + 0.25);
                }
            }
            if (highest == -2.0) { raw[y * SIZE + x] = -1; continue; }
            var dab = SchoolMath.noise(x >> 1, y >> 1);
            var fine = SchoolMath.noise(x, y);
            light = SchoolMath.limit(light + (dab - 0.5) * 0.15 + (fine - 0.5) * 0.06, 0, 1);
            var leaf = light < 0.48
                ? SchoolMath.tint(0x284344, 0x5D8960, light / 0.48)
                : SchoolMath.tint(0x5D8960, 0xC4D688, (light - 0.48) / 0.52);
            if (rim > 0.15) leaf = SchoolMath.tint(leaf, 0xD8DE92, rim * 0.28);
            if (dab > 0.86 && (y & 1) == 1) leaf = SchoolMath.tint(leaf, 0xD8D28C, 0.18);
            raw[y * SIZE + x] = leaf;
        }
    }
    static function pattern(mat:Int, x:Int, y:Int):Int {
        var u = (x + 0.5) / SIZE;
        var v = (y + 0.5) / SIZE;
        var grit = SchoolMath.noise(x, y);
        var macro = SchoolMath.noise(x >> 2, y >> 2);
        var brush = 0.5 + 0.20 * Math.sin(6.28318 * (u * 2 + v))
            + 0.12 * Math.sin(6.28318 * (u - v * 3))
            + 0.06 * Math.sin(6.28318 * (u * 5 + v * 2));
        var amount = brush * 0.65 + macro * 0.20 + grit * 0.15;
        var a = 0xBDC1B6; var b = 0xE7E1C9;
        switch (mat) {
            case BRICK:
                var row = Std.int(y / 16);
                var bx = (x + (row % 2) * 32) % 64;
                var by = y % 16;
                var colIdx = Std.int((x + (row % 2) * 32) / 64) % 2;
                a = 0x86A0CD; b = 0xB3C6E4;
                var blockVar = SchoolMath.noise(colIdx + 3, row + 7);
                amount = 0.12 + 0.48 * blockVar + 0.26 * amount + 0.08 * macro;
                if (by <= 1 || bx <= 1) {
                    // Mortero con sutil relieve y grano.
                    return SchoolMath.tint(0x6E83A1, 0x93A6C4, grit * 0.7 + (by == 1 ? 0.3 : 0.0));
                }
                if (by == 2 || bx == 2) amount += 0.22; // Bisel iluminado superior.
                if (by == 15) amount -= 0.16; // Sombra bajo el ladrillo.
            case TILE:
                a = 0xBBB2A4; b = 0xDFD9C9;
                var mx = x % 64;
                var my = y % 64;
                if (mx <= 1 || my <= 1) return SchoolMath.tint(0x7E7B73, 0xA4A096, grit);
                var tileVar = SchoolMath.noise((x >> 6) + 11, (y >> 6) + 5);
                var speck = grit > 0.975 ? -0.22 : (grit < 0.02 ? 0.12 : 0.0);
                amount = amount * 0.56 + 0.26 * tileVar + speck;
                if (mx == 2 || my == 2) amount += 0.18;
                if (mx == 63 || my == 63) amount -= 0.12;
            case PLASTER:
                a = 0xD2CFC0; b = 0xEDE8D8;
                amount = brush * 0.72 + macro * 0.18 + grit * 0.10;
            case WASH:
                a = 0x94A3BC; b = 0xBDC6D3;
                amount = brush * 0.74 + macro * 0.16 + grit * 0.10;
            case PANE:
                var sheen = 0.14 + 0.30 * v + 0.26 * SchoolMath.limit(1 - Math.abs(u + v * 0.68 - 0.86) * 7.5, 0, 1)
                    + 0.12 * SchoolMath.limit(1 - Math.abs(u + v * 0.68 - 0.64) * 14.0, 0, 1);
                var frameTint = (x < 2 || x > SIZE - 3 || y < 2 || y > SIZE - 3) ? 0.25 : 0.0;
                var glass = SchoolMath.tint(0x3B4E59, 0xADC6CA, SchoolMath.limit(sheen, 0, 1));
                return SchoolMath.tint(glass, 0x26353D, frameTint);
            case PARAPET:
                a = 0x8697A6; b = 0xB8C3C6;
                amount = 0.38 * amount + 0.34 * v + 0.14 * macro;
                if (y > SIZE - 6) amount += 0.14;
            case RAIL:
                a = 0x15415E; b = 0x3992AE;
                amount = 0.24 + 0.42 * amount + 0.24 * Math.sin(v * 6.28318);
            case DARK:
                a = 0x3C4249; b = 0x5B6468;
                amount = 0.46 * amount + 0.20 * (Math.sin(6.28318 * u * 9) * Math.sin(6.28318 * v * 9) + 1) + 0.10 * macro;
            case TIMBER, BARK, SEAT:
                if (mat == BARK) { a = 0x534439; b = 0x9C805E; }
                else if (mat == SEAT) { a = 0x976F40; b = 0xDAB073; }
                else { a = 0xA05F3D; b = 0xD89B67; }
                var grain = Math.sin(6.28318 * (u * 7.0 + 0.14 * Math.sin(v * 6.28318) + 0.065 * Math.sin(v * 18.85 + u * 11)));
                var pore = Math.sin(6.28318 * (u * 29.0 + v * 2.0));
                var seam = (mat == TIMBER && (x % 32 == 0)) ? -0.22 : 0.0;
                amount = 0.36 * amount + 0.36 * (0.5 + 0.5 * grain) + 0.10 * (0.5 + 0.5 * pore) + 0.10 + seam;
            case CEILING:
                a = 0xBAC5B9; b = 0xE8EBD9;
                if (x <= 1 || y % 64 <= 1) return SchoolMath.tint(0x9BA6A0, 0xAAB4AD, grit);
                if (x == 2 || y % 64 == 2) amount += 0.10;
            case GLASS:
                var sky = SchoolMath.tint(0xA4D0D4, 0x739FB6, v);
                var crown = 0.24 + 0.08 * Math.sin(14 * u) + 0.055 * Math.cos(35 * u) + 0.04 * Math.sin(75 * u);
                var color = v < crown ? SchoolMath.tint(0x477877, 0x7BA18C, amount) : sky;
                var streakA = Math.abs(u * 0.8 + v - 0.83);
                var streakB = Math.abs(u * 0.8 + v - 0.61);
                var gloss = (streakA < 0.05 ? 0.30 : (streakB < 0.025 ? 0.18 : 0.02)) + 0.06 * amount;
                return SchoolMath.tint(color, 0xE4F4E7, gloss);
            case TACTILE:
                var dx = (x % 32 - 15.5) / 16.0;
                var dy = (y % 32 - 15.5) / 16.0;
                var dist2 = dx * dx + dy * dy;
                if (dist2 < 0.34) {
                    var dome = SchoolMath.limit(0.5 + dy * 0.9 - dx * 0.3, 0, 1);
                    return SchoolMath.tint(0xA86E14, 0xFAD160, dome);
                }
                if (dist2 < 0.42) return 0x9C6B19;
                a = 0xC98E22; b = 0xF0BB47;
            case COURT:
                a = 0x45505A; b = 0x6F777A;
                amount = 0.46 + (brush - 0.5) * 0.18 + (macro - 0.5) * 0.16 + (grit - 0.5) * 0.18;
            case LINE:
                a = 0xDEDCC6; b = 0xFFF7DA;
                amount = brush * 0.6 + grit * 0.4;
            case DOOR:
                a = 0xC1CCC7; b = 0xE7E8D8;
                amount = brush * 0.72 + macro * 0.18 + grit * 0.10;
            case ROOF:
                a = 0x5C423E; b = 0x96735F;
                var rib = 0.5 + 0.5 * Math.sin(u * 6.28318 * 8);
                amount = 0.40 * amount + 0.44 * rib;
            case LAMP:
                var core = 0.4 + 0.5 * Math.sin(u * Math.PI);
                return SchoolMath.tint(0xFFE7A8, 0xFFFFF5, 0.25 + 0.45 * v + 0.3 * core);
            case TABLE:
                a = 0x205477; b = 0x4B8CA4;
                amount = 0.35 + 0.45 * brush + 0.15 * macro;
            case AZURE:
                a = 0x427895; b = 0x80B5C9;
            case OCHRE:
                a = 0xB67D24; b = 0xF7BE56;
            case CONCRETE:
                a = 0x818486; b = 0xB6AEA3;
                amount = brush * 0.50 + macro * 0.30 + grit * 0.20;
            case EARTH:
                a = 0x4F4B39; b = 0x877858;
                amount = macro * 0.5 + grit * 0.35 + brush * 0.15;
            case GRASS:
                a = 0x6B8450; b = 0xA6B072;
                amount = 0.58 * brush + 0.22 * macro + 0.20 * grit;
            case FAR_HILL:
                a = 0x86ABAE; b = 0x9FBDBD;
                amount = brush * 0.7 + macro * 0.3;
            case NEAR_HILL:
                a = 0x618C87; b = 0x84A69E;
                amount = brush * 0.65 + macro * 0.35;
            case BOARD:
                var chalk = Math.abs(v - (0.53 + 0.15 * Math.sin(u * 15))) < 0.011 && u > 0.10 && u < 0.68;
                var stave = u > 0.55 && u < 0.90 && v > 0.20 && v < 0.44 && (y % 6 == 0);
                var note1 = (u - 0.63) * (u - 0.63) + (v - 0.31) * (v - 0.31) < 0.00055;
                var note2 = (u - 0.73) * (u - 0.73) + (v - 0.26) * (v - 0.26) < 0.00055;
                var note3 = (u - 0.81) * (u - 0.81) + (v - 0.36) * (v - 0.36) < 0.00055;
                if (chalk || stave || note1 || note2 || note3) return SchoolMath.tint(0xC8D4B6, 0xE6ECDA, grit * 0.5);
                a = 0x2C504F; b = 0x4E7469;
                amount = macro * 0.55 + brush * 0.35 + grit * 0.10;
            case MURAL:
                // Afiche original: cordillera violeta, disco solar con halo, nubes y golondrinas.
                var color = SchoolMath.tint(0xEEAB7B, 0x73C6C6, v);
                var dx = u - 0.69; var dy = v - 0.68;
                var sd = Math.sqrt(dx * dx + dy * dy);
                if (sd < 0.24) color = SchoolMath.tint(color, 0xFFE6A3, (1.0 - sd / 0.24) * 0.45);
                if (sd < 0.145) color = SchoolMath.tint(0xFFD670, 0xFFF2BC, 1.0 - sd / 0.145);
                if (v < 0.33 + 0.27 * Math.abs(Math.sin(6.0 * u + 0.3))) {
                    var ridgeShade = SchoolMath.limit((v - 0.22) * 2.5, 0, 1);
                    color = SchoolMath.tint(0x5B6490, 0x7B83B0, ridgeShade);
                }
                if (v < 0.20 + 0.15 * Math.sin(8.0 * u + 1.0)) color = 0x466D81;
                if (v < 0.11 + 0.095 * Math.sin(7.0 * u)) color = 0x315663;
                var wing = Math.abs(v - (0.76 + Math.abs(u - 0.29) * 0.45));
                if (u > 0.20 && u < 0.38 && wing < 0.011) color = 0x3B435B;
                var wing2 = Math.abs(v - (0.81 + Math.abs(u - 0.41) * 0.42));
                if (u > 0.35 && u < 0.47 && wing2 < 0.008) color = 0x464E67;
                return SchoolMath.tint(color, 0xF0CC99, grit * 0.055);
            default: {}
        }
        return SchoolMath.tint(a, b, amount);
    }
}

private typedef Ink = SchoolPaint;

private class SchoolScene {
    public static inline var STOREY:Float = 3.40;
    public static inline var STEPS:Int = 10;
    public var faces:Array<SchoolFace> = [];
    public var solids:Array<SchoolBounds> = [];
    public var floors:Array<SchoolBounds> = [];
    public var lamps:Array<SchoolPoint> = [];
    var blockers:Array<SchoolBounds> = [];

    public function new() {
        gallery();
        stairs();
        gym();
        classroom();
        garden();
        lowerPatio();
        bakeLight();
    }
    inline function point(x:Float,y:Float,z:Float):SchoolPoint {
        return new SchoolPoint(x,y,z);
    }
    function face(a:SchoolPoint,b:SchoolPoint,c:SchoolPoint,d:SchoolPoint,mat:Int,both:Bool=false):Void {
        var per=Ink.period(mat);
        faces.push(new SchoolFace(a,b,c,d,mat,per,per,both));
    }
    function plane(x:Float,y:Float,z:Float,ux:Float,uy:Float,uz:Float,
            vx:Float,vy:Float,vz:Float,mat:Int,both:Bool=false):Void {
        face(point(x,y,z),point(x+ux,y+uy,z+uz),point(x+ux+vx,y+uy+vy,z+uz+vz),
            point(x+vx,y+vy,z+vz),mat,both);
    }
    function block(x0:Float,y0:Float,z0:Float,x1:Float,y1:Float,z1:Float,
            mat:Int,solid:Bool=false,shadow:Bool=false):Void {
        var w=x1-x0; var h=y1-y0; var d=z1-z0;
        plane(x0,y1,z1,w,0,0,0,0,-d,mat);
        plane(x0,y0,z0,w,0,0,0,0,d,mat);
        plane(x0,y0,z0,0,0,d,0,h,0,mat);
        plane(x1,y0,z1,0,0,-d,0,h,0,mat);
        plane(x1,y0,z0,-w,0,0,0,h,0,mat);
        plane(x0,y0,z1,w,0,0,0,h,0,mat);
        if (mat == Ink.LAMP) {
            lamps.push(point((x0 + x1) * 0.5, y0 - 0.08, (z0 + z1) * 0.5));
        }
        if (solid || shadow) {
            var bounds=new SchoolBounds(x0,y0,z0,x1,y1,z1);
            if (solid) solids.push(bounds);
            if (shadow) blockers.push(bounds);
        }
    }
    function floorRect(x0:Float,z0:Float,x1:Float,z1:Float,y:Float,mat:Int):Void {
        plane(x0,y,z1,x1-x0,0,0,0,0,z0-z1,mat);
        floors.push(new SchoolBounds(x0,y,z0,x1,y,z1));
    }
    // Barra de sección poligonal entre dos puntos, incluidos tramos inclinados.
    function rod(ax:Float,ay:Float,az:Float,bx:Float,by:Float,bz:Float,
            radius:Float,mat:Int,sides:Int=4):Void {
        var dx=bx-ax; var dy=by-ay; var dz=bz-az;
        var len=Math.sqrt(dx*dx+dy*dy+dz*dz);
        if (len<0.0001) return;
        dx/=len; dy/=len; dz/=len;
        var l=Math.sqrt(dx*dx+dz*dz);
        var ux=l<0.0001 ? 1.0 : dz/l;
        var uz=l<0.0001 ? 0.0 : -dx/l;
        var vx=dy*uz; var vy=dz*ux-dx*uz; var vz=-dy*ux;
        var first:Array<SchoolPoint> = []; var last:Array<SchoolPoint> = [];
        for (i in 0...sides) {
            var angle=(i+0.5)*Math.PI*2/sides;
            var s=Math.sin(angle)*radius; var c=Math.cos(angle)*radius;
            var x=c*ux+s*vx; var y=s*vy; var z=c*uz+s*vz;
            first.push(point(ax+x,ay+y,az+z));
            last.push(point(bx+x,by+y,bz+z));
        }
        for (i in 0...sides) {
            var j=(i+1)%sides;
            face(first[i],first[j],last[j],last[i],mat);
        }
    }
    function gallery():Void {
        // Tres niveles con una galería abierta hacia la cancha.
        for (level in 0...3) {
            var y=level*STOREY;
            block(5.75,y-0.19,-14,9.75,y-0.015,16,Ink.CEILING,true,true);
            floorRect(5.75,-14,9.75,16,y,level==0 ? Ink.CONCRETE : Ink.TILE);
            block(5.72,y,15.85,9.7,y+2.95,16.05,Ink.BRICK,true,true);
            plane(6.3,y+0.85,15.83,2.45,0,0,0,1.37,0,Ink.MURAL,true);
            if (level>0) {
                var railFrom=level==1 ? -11.88 : -14.20;
                block(5.75,y,railFrom,5.94,y+1.00,15.85,Ink.PARAPET,true,true);
                block(5.70,y+1.00,railFrom,5.98,y+1.065,15.85,Ink.DOOR);
                if (level==1) block(5.75,y,-14.20,5.94,y+1.02,-13.76,Ink.PARAPET,true);
                for (i in 0...10) {
                    var z=-13.9+i*3;
                    block(5.935,y+0.045,z,5.95,y+0.99,z+0.026,Ink.CONCRETE);
                }
            } else {
                plane(5.98,y+0.012,15.75,0.085,0,0,0,0,-29.7,Ink.OCHRE);
            }
            // Cada módulo tiene zócalo, ladrillo, dintel y ventanas altas.
            for (bay in 0...5) {
                var z=-14+bay*6.0;
                block(9.48,y,z,9.76,y+3.22,z+0.24,Ink.PLASTER,true,true);
                block(9.54,y,z+0.24,9.77,y+2.15,z+3.91,Ink.BRICK,true,true);
                block(9.51,y,z+0.24,9.55,y+0.105,z+3.91,Ink.SEAT);
                block(9.54,y+2.77,z+0.24,9.77,y+3.23,z+5.98,Ink.PLASTER,true,true);
                block(9.53,y+2.12,z+0.24,9.73,y+2.20,z+3.91,Ink.DOOR);
                windowX(9.55,y+2.20,z+0.30,3.54,0.56,4);
                var open=(level==1 && bay==2);
                if (!open) doors(9.63,y,z+3.94,2.02);
                block(9.54,y+2.37,z+3.90,9.75,y+2.79,z+5.99,Ink.PLASTER,true);
                if (level==1 && bay==1) {
                    block(9.48,y+1.14,z+0.67,9.53,y+1.84,z+1.96,Ink.SEAT);
                    plane(9.47,y+1.18,z+0.72,0,0,1.19,0,0.62,0,Ink.MURAL);
                }
                if (bay%2==0) {
                    block(5.76,y,z+0.08,6.02,y+3.23,z+0.32,Ink.PLASTER,true,true);
                }
                block(7.52,y+3.17,z+1.00,7.74,y+3.20,z+2.72,Ink.DARK);
                block(7.54,y+3.135,z+1.04,7.72,y+3.17,z+2.68,Ink.LAMP);
            }
        }
        block(5.67,10.02,-14.12,9.84,10.20,16.12,Ink.CEILING,true,true);
        // El último tramo de celosía deja abierta la vista principal al patio.
        for (level in 1...3) {
            for (section in 0...2) {
                var start=section==0 ? -13.80 : 10.05;
                var end=section==0 ? -3.52 : 15.80;
                for (i in 0...4) {
                    var y=level*STOREY+1.30+i*0.24;
                    plane(5.76,y,start,0.125,0.085,0,0,0,end-start,Ink.PARAPET,true);
                    block(5.865,y+0.065,start,5.895,y+0.092,end,Ink.DOOR);
                }
                for (k in 0...3) {
                    var rz=start+(end-start)*k/2;
                    block(5.77,level*STOREY+1.035,rz,5.825,level*STOREY+2.17,rz+0.046,Ink.RAIL);
                }
            }
        }
        // Un mirador transversal ofrece el encuadre de la cancha bajo el arco.
        block(-9.8,STOREY-0.2,-17.5,5.94,STOREY-0.012,-14.0,Ink.CEILING,true,true);
        floorRect(-9.8,-17.5,5.98,-14.0,STOREY,Ink.TILE);
        block(4.43,STOREY-0.19,-14.12,5.95,STOREY-0.012,-11.72,Ink.CEILING,true,true);
        floorRect(4.43,-14.12,6.10,-11.72,STOREY,Ink.TILE);
        block(4.43,STOREY,-14.0,4.57,STOREY+0.97,-11.72,Ink.PARAPET,true);
        block(4.43,STOREY,-11.84,5.78,STOREY+0.97,-11.72,Ink.PARAPET,true);
        block(-9.82,STOREY,-14.13,4.54,STOREY+0.88,-13.97,Ink.PARAPET,true);
        block(-9.84,STOREY+0.88,-14.16,4.54,STOREY+0.95,-13.95,Ink.DOOR);
        block(-9.82,STOREY,-17.55,5.80,STOREY+1.02,-17.4,Ink.PARAPET,true);
        block(-9.82,STOREY,-17.51,-9.66,STOREY+1.02,-14.0,Ink.PARAPET,true);
        block(9.55,0,-20.65,9.82,10.05,-14,Ink.PLASTER,true,true);
    }
    function windowX(x:Float,y:Float,z:Float,width:Float,height:Float,count:Int,exterior:Bool=false):Void {
        if (!exterior) plane(x+0.035,y,z,0,0,width,0,height,0,Ink.PANE);
        // Bisel y montantes delgados sobre el vidrio.
        block(x-0.018,y,z,x+0.02,y+0.038,z+width,Ink.DOOR);
        block(x-0.018,y+height-0.04,z,x+0.02,y+height,z+width,Ink.DOOR);
        for (i in 0...(count+1)) {
            var off=z+width/count*i;
            block(x-0.025,y,off-0.018,x+0.02,y+height,off+0.018,Ink.DOOR);
        }
    }
    function doors(x:Float,y:Float,z:Float,width:Float):Void {
        for (i in 0...2) {
            var at=z+width*0.5*i;
            block(x,y,at+0.015,x+0.10,y+2.35,at+width*0.5-0.015,Ink.DOOR,true);
            var glass=at+(i==0 ? width*0.27 : width*0.11);
            plane(x-0.007,y+0.98,glass-0.03,0,0,0.31,0,1.0,0,Ink.DARK);
            plane(x-0.013,y+1.02,glass,0,0,0.25,0,0.92,0,Ink.PANE);
        }
        block(x-0.062,y+0.90,z+width*0.45,x-0.018,y+0.96,z+width*0.49,Ink.DARK);
        block(x-0.095,y+0.93,z+width*0.38,x-0.056,y+0.97,z+width*0.49,Ink.LINE);
    }
    function stairs():Void {
        // Escalera de dos tramos por nivel. La huella visible también soporta al jugador.
        for (j in 0...2) {
            var y=j*STOREY;
            block(5.79,y+1.51,-20.55,9.62,y+1.685,-18.45,Ink.DARK,true,true);
            floorRect(5.79,-20.55,9.62,-18.45,y+1.70,Ink.DARK);
            for (i in 0...STEPS) {
                var far=-18.45+i*0.445;
                tread(5.85,7.65,far,far+0.445,y+(STEPS-i)*0.17);
                tread(7.84,9.58,far,far+0.445,y+1.70+(i+1)*0.17);
            }
            plane(9.542,y+1.49,-18.45,0,1.70,4.45,0,1.35,0,Ink.WASH);
            plane(5.874,y+1.49,-18.45,0,-1.70,4.45,0,1.35,0,Ink.WASH,true);
            for (k in 0...3) {
                var f=(k+0.5)/3; var rz=-18.45+4.45*f;
                rod(9.43,y+2.61+f*1.70,rz,9.54,y+2.50+f*1.70,rz,0.036,Ink.RAIL);
            }
            stairRail(7.65,y+1.7,y,-18.45,-14.0,true);
            stairRail(7.86,y+1.7,y+3.4,-18.45,-14.0,true);
            stairRail(9.44,y+1.7,y+3.4,-18.45,-14.0,false);
            stairRail(5.99,y+1.7,y,-18.45,-14.0,false);
            plane(5.94,y+1.711,-18.49,1.62,0,0,0,0,-0.34,Ink.TACTILE);
            plane(7.94,y+1.711,-18.49,1.55,0,0,0,0,-0.34,Ink.TACTILE);
        }
        for (j in 0...3) {
            var y=j*STOREY;
            plane(5.95,y+0.014,-13.53,1.64,0,0,0,0,-0.42,Ink.TACTILE);
            plane(7.92,y+0.014,-13.53,1.56,0,0,0,0,-0.42,Ink.TACTILE);
            block(5.73,y,-20.54,5.87,y+3.34,-14,Ink.PLASTER,true,true);
            block(5.76,y,-20.63,9.77,y+0.60,-20.50,Ink.BRICK,true,true);
            block(5.76,y+2.91,-20.63,9.77,y+3.38,-20.50,Ink.PLASTER,true,true);
            block(5.76,y+0.60,-20.63,5.99,y+2.91,-20.50,Ink.PLASTER,true,true);
            block(9.48,y+0.60,-20.63,9.77,y+2.91,-20.50,Ink.PLASTER,true,true);
            for (k in 0...8) {
                var x=6.0+k*0.49;
                block(x,y+0.60,-20.57,x+0.028,y+2.92,-20.51,Ink.RAIL);
            }
            for (k in 0...3) {
                var h=y+0.72+k*0.68;
                block(5.98,h,-20.56,9.48,h+0.035,-20.49,Ink.RAIL);
            }
        }
        // Pretiles de cierre junto a los tramos que comienzan/terminan en el edificio.
        block(7.84,0,-14.13,9.58,1.06,-13.98,Ink.PARAPET,true);
        block(5.83,6.80,-14.13,7.67,7.86,-13.98,Ink.PARAPET,true);
        block(5.72,9.92,-20.65,9.86,10.14,-14.02,Ink.CEILING,false,true);
    }
    function tread(x0:Float,x1:Float,z0:Float,z1:Float,top:Float):Void {
        block(x0,top-0.185,z0,x1,top-0.006,z1,Ink.DARK);
        floorRect(x0,z0,x1,z1,top,Ink.DARK);
        var edge=x0>7.7 ? z0 : z1-0.032;
        plane(x0,top+0.003,edge+0.032,x1-x0,0,0,0,0,-0.032,Ink.CONCRETE);
    }
    function stairRail(x:Float,y0:Float,y1:Float,z0:Float,z1:Float,pickets:Bool):Void {
        rod(x,y0+0.95,z0,x,y1+0.95,z1,0.057,Ink.RAIL,6);
        if (pickets) {
            for (i in 0...12) {
                var f=i/11.0; var z=SchoolMath.mix(z0,z1,f); var y=SchoolMath.mix(y0,y1,f);
                block(x-0.018,y,z-0.020,x+0.018,y+0.94,z+0.020,Ink.RAIL);
            }
            // Colisión continua a lo largo de la baranda, también a media altura.
            for (i in 0...STEPS) {
                var f=(i+0.5)/STEPS; var y=SchoolMath.mix(y0,y1,f);
                solids.push(new SchoolBounds(x-0.035,y-0.1,z0+i*(z1-z0)/STEPS,
                    x+0.035,y+0.98,z0+(i+1)*(z1-z0)/STEPS));
            }
        }
    }

    function gym():Void {
        floorRect(-18,-14,5.8,16,0,Ink.CONCRETE);
        plane(-15.1,0.014,14.0,18.9,0,0,0,0,-26.2,Ink.COURT);
        var mid=-5.65;
        courtLine(-14.55,-7.70,3.25,-7.70);
        courtLine(-14.55,13.38,3.25,13.38);
        courtLine(-14.55,-7.70,-14.55,13.38);
        courtLine(3.25,-7.70,3.25,13.38);
        courtLine(-14.55,2.84,3.25,2.84);
        arc(mid,2.84,2.35,0,Math.PI*2);
        for (i in 0...2) {
            var z=i==0 ? -7.68 : 13.36;
            var sign=i==0 ? 1 : -1;
            var end=z+sign*4.45;
            courtLine(mid-2.1,z,mid-2.1,end);
            courtLine(mid+2.1,z,mid+2.1,end);
            courtLine(mid-2.1,end,mid+2.1,end);
            arc(mid,end,1.65,i==0 ? 0 : Math.PI,i==0 ? Math.PI : 2*Math.PI);
            goal(mid,z,sign);
        }
        var xs=[-16.2,-15.05,-13.10,-9.40,-5.65,-1.90,1.80,3.75,4.90];
        var ys=[5.74,7.03,7.84,8.57,8.86,8.57,7.84,7.03,5.74];
        for (bay in 0...6) {
            var z=-13.40+bay*5.4;
            for (i in 0...(xs.length-1)) {
                var lo=xs[i]; var hi=xs[i+1];
                var skylight=(i==2 || i==5) && bay%2==0;
                roofPanel(lo,ys[i],hi,ys[i+1],z,z+2.02);
                if (skylight) {
                    plane(lo,ys[i]+0.02,z+2.02,hi-lo,ys[i+1]-ys[i],0,0,0,1.25,Ink.LAMP,true);
                } else {
                    roofPanel(lo,ys[i],hi,ys[i+1],z+2.02,z+3.27);
                }
                roofPanel(lo,ys[i],hi,ys[i+1],z+3.27,z+5.4);
                if (i%2==0) rod(lo,ys[i]-0.06,z,lo,ys[i]-0.06,z+5.4,0.075,Ink.TIMBER);
                // Costillas de madera laminada con encuentros curvos facetados.
                plane(lo,ys[i]-0.49,z,hi-lo,ys[i+1]-ys[i],0,0,0,0.36,Ink.TIMBER,true);
                plane(lo,ys[i]-0.49,z,hi-lo,ys[i+1]-ys[i],0,0,0.51,0,Ink.TIMBER,true);
                plane(lo,ys[i]-0.49,z+0.36,hi-lo,ys[i+1]-ys[i],0,0,0.51,0,Ink.TIMBER,true);
            }
            for (side in 0...2) {
                var px=side==0 ? -16.18 : 4.86;
                var inward=side==0 ? 1 : -1;
                block(px-0.31,0,z-0.10,px+0.31,0.48,z+0.58,Ink.PLASTER,true,true);
                block(px-0.23,0.48,z-0.02,px+0.23,5.85,z+0.41,Ink.TIMBER,true,true);
                rod(px,4.32,z+0.17,px+inward*1.22,6.90,z+0.17,0.25,Ink.TIMBER);
            }
        }
        pingPong(1.08,-7.90);
        pingPong(-12.30,-6.25);
    }
    function roofPanel(x0:Float,y0:Float,x1:Float,y1:Float,z0:Float,z1:Float):Void {
        plane(x0,y0,z0,x1-x0,y1-y0,0,0,0,z1-z0,Ink.ROOF,true);
        var mid=(y0+y1)*0.5;
        blockers.push(new SchoolBounds(x0,mid,z0,x1,mid+0.17,z1));
    }
    function courtLine(ax:Float,az:Float,bx:Float,bz:Float):Void {
        var dx=bx-ax; var dz=bz-az; var len=Math.sqrt(dx*dx+dz*dz);
        var ox=-dz/len*0.056; var oz=dx/len*0.056;
        plane(ax-ox,0.027,az-oz,dx,0,dz,2*ox,0,2*oz,Ink.LINE,true);
    }
    function arc(x:Float,z:Float,r:Float,start:Float,end:Float):Void {
        var count=Std.int(Math.ceil((end-start)*6));
        for (i in 0...count) {
            var a=start+(end-start)*i/count; var b=start+(end-start)*(i+1)/count;
            courtLine(x+r*Math.cos(a),z+r*Math.sin(a),x+r*Math.cos(b),z+r*Math.sin(b));
        }
    }
    function goal(x:Float,z:Float,s:Int):Void {
        var back=z-s*0.82;
        for (side in 0...2) {
            var a=x+(side==0 ? -1.65 : 1.65);
            rod(a,0,z,a,2.10,z,0.055,Ink.LINE);
            rod(a,0,back,a,2.10,z,0.039,Ink.LINE);
            rod(a,0,back,a,0,z,0.044,Ink.LINE);
        }
        rod(x-1.66,2.10,z,x+1.66,2.10,z,0.058,Ink.LINE);
        rod(x-1.66,0.07,back,x+1.66,0.07,back,0.045,Ink.LINE);
        for (i in 1...10) {
            var a=x-1.65+i*0.33;
            rod(a,0.09,back,a,2.08,z,0.014,Ink.PARAPET);
        }
        rod(x,0,z-s*1.02,x,3.45,z-s*1.02,0.089,Ink.OCHRE);
        var front=z-s*0.35;
        block(x-0.83,2.78,front-0.045,x+0.83,3.80,front+0.045,Ink.DOOR);
        // Pletinas posteriores del tablero, visibles desde el balcón.
        var backPlate=front-s*0.058;
        rod(x-0.72,2.89,backPlate,x-0.72,3.68,backPlate,0.038,Ink.DARK);
        rod(x-0.72,3.68,backPlate,x+0.72,3.68,backPlate,0.038,Ink.DARK);
        rod(x+0.72,3.68,backPlate,x+0.72,2.89,backPlate,0.038,Ink.DARK);
        rod(x-0.68,2.89,backPlate,x+0.54,3.55,backPlate,0.042,Ink.DARK);
        rod(x+0.52,3.54,backPlate,x,3.18,z-s*1.02,0.055,Ink.DARK);
        var paintZ=front+s*0.053;
        for (i in 0...2) {
            var xx=x-0.34+i*0.68;
            plane(xx,2.99,paintZ,0.032,0,0,0,0.47,0,Ink.ROOF,true);
            plane(x-0.34,3.00+i*0.44,paintZ,0.70,0,0,0,0.028,0,Ink.ROOF,true);
        }
        for (i in 0...12) {
            var a=i*Math.PI/6; var b=(i+1)*Math.PI/6;
            rod(x+0.255*Math.cos(a),3.02,front+s*0.33+0.255*Math.sin(a),
                x+0.255*Math.cos(b),3.02,front+s*0.33+0.255*Math.sin(b),0.032,Ink.OCHRE);
            if (i%2==0) rod(x+0.25*Math.cos(a),3.00,front+s*0.33+0.25*Math.sin(a),
                x+0.155*Math.cos(b),2.71,front+s*0.33+0.155*Math.sin(b),0.018,Ink.LINE);
        }
    }
    function pingPong(x:Float,z:Float):Void {
        block(x-0.75,0.77,z-1.34,x+0.75,0.83,z+1.34,Ink.TABLE,true,true);
        for (j in 0...2) {
            var side=j==0 ? -1 : 1;
            var sx=x+side*0.71; var sz=z+side*1.27;
            plane(sx-0.015,0.839,z+1.29,0.031,0,0,0,0,-2.58,Ink.LINE);
            plane(x-0.71,0.839,sz,1.42,0,0,0,0,-0.03,Ink.LINE);
            for (i in 0...2) {
                var pz=z+(i==0 ? -0.89 : 0.89);
                block(sx-0.065,0,pz,sx+0.012,0.78,pz+0.075,Ink.DARK);
            }
        }
        block(x-0.81,0.84,z-0.02,x+0.81,0.98,z+0.02,Ink.DARK);
        block(x-0.82,0.98,z-0.02,x+0.82,1.01,z+0.02,Ink.LINE);
    }
    function classroom():Void {
        var y=STOREY;
        // Sala de música inventada, abierta sólo en el segundo nivel.
        floorRect(9.43,-2.0,16.30,4.0,y,Ink.TILE);
        block(9.46,y-0.20,-2.0,16.50,y-0.014,4.18,Ink.CEILING,true,true);
        block(9.53,y,-2.18,16.45,y+3.16,-2.00,Ink.PLASTER,true,true);
        block(9.52,y,4.02,16.47,y+3.16,4.19,Ink.BRICK,true,true);
        block(16.28,y,-2.02,16.52,y+0.98,4.14,Ink.BRICK,true,true);
        block(16.27,y+2.67,-2.02,16.52,y+3.18,4.14,Ink.PLASTER,true,true);
        windowX(16.28,y+0.98,-1.98,5.96,1.70,5,true);
        block(16.17,y+0.96,-2.0,16.34,y+1.015,4.03,Ink.DOOR);
        block(9.62,y,-2.00,16.28,y+0.115,-1.965,Ink.SEAT);
        block(9.62,y,3.98,16.28,y+0.115,4.02,Ink.SEAT);
        solids.push(new SchoolBounds(16.30,y,-2.0,16.48,y+3.21,4.05));
        block(9.5,y+3.19,-2.18,16.5,y+3.34,4.2,Ink.CEILING,true,true);
        block(10.82,y+0.96,-2.0,14.82,y+2.40,-1.93,Ink.SEAT);
        plane(10.90,y+1.04,-1.921,3.84,0,0,0,1.28,0,Ink.BOARD);
        block(10.85,y+0.95,-1.94,14.80,y+1.0,-1.78,Ink.DOOR);
        for (i in 0...3) for (j in 0...2) {
            var x=11.20+i*1.58; var z=-0.02+j*1.9;
            block(x-0.51,y+0.72,z-0.30,x+0.51,y+0.79,z+0.30,Ink.SEAT,true,true);
            if ((i+j)%2==0) {
                block(x-0.36,y+0.794,z-0.16,x+0.10,y+0.812,z+0.10,Ink.LINE);
                block(x-0.36,y+0.813,z-0.16,x+0.10,y+0.828,z+0.10,(i+j)%3==0 ? Ink.TABLE : Ink.OCHRE);
            }
            for (side in 0...2) {
                var sx=x+(side==0 ? -0.39 : 0.39);
                for (k in 0...2) {
                    var sz=z+(k==0 ? -0.22 : 0.22);
                    block(sx-0.024,y,sz-0.025,sx+0.024,y+0.73,sz+0.025,Ink.DARK);
                }
            }
            block(x-0.24,y+0.40,z+0.47,x+0.24,y+0.46,z+0.92,Ink.TIMBER,true);
            block(x-0.24,y+0.46,z+0.87,x+0.24,y+0.87,z+0.93,Ink.TIMBER,true);
            for (side in 0...2) {
                var sx=x+(side==0 ? -0.20 : 0.20);
                rod(sx,y,z+0.49,sx,y+0.40,z+0.51,0.034,Ink.DARK);
                rod(sx,y,z+0.92,sx,y+0.40,z+0.89,0.034,Ink.DARK);
            }
        }
        block(13.0,y+3.12,0.12,13.27,y+3.18,1.98,Ink.LAMP);
    }
    function bench(x:Float,z:Float,alongZ:Bool):Void {
        var halfX=alongZ ? 0.22 : 1.18;
        var halfZ=alongZ ? 1.18 : 0.22;
        block(x-halfX,0.43,z-halfZ,x+halfX,0.51,z+halfZ,Ink.SEAT,true,true);
        for (j in 0...2) {
            var dir=j==0 ? -1 : 1;
            var dx=alongZ ? 0.0 : dir*0.88, dz=alongZ ? dir*0.88 : 0.0;
            block(x+dx-(alongZ ? 0.18 : 0.05),0,z+dz-(alongZ ? 0.05 : 0.18),
                x+dx+(alongZ ? 0.18 : 0.05),0.44,z+dz+(alongZ ? 0.05 : 0.18),Ink.OCHRE);
        }
    }
    function lowerPatio():Void {
        // Galería de planta baja y patio exterior de juego con escalera metálica.
        floorRect(4.20,16.0,17.50,25.0,0,Ink.CONCRETE);
        block(17.20,0,16.2,17.47,3.12,25.0,Ink.BRICK,true,true);
        block(14.38,2.21,16.15,17.55,2.41,22.10,Ink.CEILING,false,true);
        for (j in 0...3) {
            var z=16.50+j*2.72;
            block(14.39,0,z,14.49,2.24,z+0.11,Ink.DOOR,true,true);
            block(17.04,0,z,17.23,3.03,z+0.21,Ink.PLASTER,true);
        }
        bench(9.13,-4.67,true);
        bench(9.12,11.12,true);
        bench(16.55,19.39,true);
        // Mesa auxiliar y un mural de papeles de colores.
        block(8.83,0.77,6.50,9.39,0.84,7.88,Ink.SEAT,true,true);
        for (j in 0...2) for (k in 0...2) {
            var x=8.90+j*0.39, z=6.58+k*1.20;
            block(x-0.035,0,z-0.035,x+0.035,0.78,z+0.035,Ink.DARK);
        }
        plane(9.495,0.97,5.06,0,0,1.86,0,1.0,0,Ink.MURAL);
        for (j in 0...2) {
            var x=8.94+j*0.44;
            block(x-0.12,0,8.23,x+0.12,0.33,8.48,j==0 ? Ink.TABLE : Ink.OCHRE,true);
            block(x-0.14,0.31,8.22,x+0.14,0.36,8.50,j==0 ? Ink.RAIL : Ink.SEAT);
        }
        var left=10.65; var z0=22.40; var z1=23.86; var run=0.33;
        for (i in 0...12) {
            var x=left+i*run, top=(i+1)*0.18;
            block(x,top-0.065,z0,x+run,top-0.005,z1,Ink.TABLE);
            floorRect(x,z0,x+run,z1,top,Ink.DARK);
            plane(x,top+0.003,z1,0.035,0,0,0,0,z0-z1,Ink.LINE);
        }
        var end=left+12*run; var high=12*0.18;
        for (j in 0...2) {
            var z=j==0 ? z0 : z1;
            rod(left,0.04,z,end,high-0.06,z,0.09,Ink.RAIL);
            rod(left,1.00,z,end,high+0.96,z,0.057,Ink.RAIL,6);
            rod(left,0.58,z,end,high+0.53,z,0.030,Ink.AZURE);
            for (i in 0...7) {
                var x=left+run*2*i, y=high*i/6;
                rod(x,y,z,x,y+0.96,z,0.040,Ink.RAIL);
            }
            for (i in 0...12) {
                var x=left+run*i, y=0.18*i;
                solids.push(new SchoolBounds(x,y-0.02,z-0.018,x+run,y+1.08,z+0.018));
            }
        }
        block(end,high-0.16,z0-0.04,17.15,high-0.008,z1+0.05,Ink.RAIL,true,true);
        floorRect(end,z0,17.15,z1,high,Ink.DARK);
        for (j in 0...2) {
            var z=j==0 ? z0 : z1;
            for (k in 0...3) {
                var x=end+0.1+k*1.12;
                block(x-0.035,0,z-0.035,x+0.035,high+0.99,z+0.035,Ink.RAIL,true);
            }
            block(end,high+0.92,z-0.035,17.15,high+1.00,z+0.035,Ink.RAIL,true);
        }
        solids.push(new SchoolBounds(17.06,high,z0,17.15,high+1.02,z1));
        block(17.06,high+0.94,z0,17.15,high+1.00,z1,Ink.RAIL);
    }
    function garden():Void {
        floorRect(-20,-17,-17.99,19,0,Ink.CONCRETE);
        floorRect(-18,16,5.75,19,0,Ink.TILE);
        floorRect(-18,-17,5.75,-14,0,Ink.TILE);
        plane(-90,-0.075,86,180,0,0,0,0,-172,Ink.GRASS);
        for (side in 0...2) {
            var sign=side==0 ? -1 : 1;
            for (layer in 0...2) {
                var dist=sign*(layer==0 ? 61.0 : 44.0);
                for (j in 0...18) {
                    var xa=-81+j*9.0;
                    var y0=ridge(xa,layer); var y1=ridge(xa+9.0,layer);
                    face(point(xa,-0.5,dist),point(xa+9,-0.5,dist),point(xa+9,y1,dist),
                        point(xa,y0,dist),layer==0 ? Ink.FAR_HILL : Ink.NEAR_HILL,true);
                }
            }
        }
        // Contrafachada y árboles de fondo. El mural y los reflejos son originales.
        block(-19.38,0,-16.74,-18.92,5.48,17.3,Ink.BRICK,true,true);
        for (i in 0...7) {
            var z=-15.86+i*4.65;
            plane(-18.91,1.62,z+3.82,0,0,-3.82,0,1.52,0,Ink.GLASS);
            block(-18.92,1.57,z,-18.75,1.66,z+3.86,Ink.DOOR);
            block(-18.91,0,z-0.26,-18.74,5.42,z-0.06,Ink.PLASTER,true);
        }
        block(-19.45,5.45,-16.90,-18.65,5.72,17.55,Ink.TIMBER,false,true);
        for (i in 0...7) {
            tree(-16.5+i*3.79,18.3+(i%2)*1.8,0.82+0.21*(i%3),i+3);
            tree(-15.7+i*4.25,-23.6-(i%2)*1.5,0.90+0.12*(i%3),i+11);
        }
        for (i in 0...3) tree(-20.0-i*0.8,-9.0+i*9.0,1.13,i+21);
        for (i in 0...5) tree(24+(i%2)*1.6,-10.0+i*5.7,0.90+(i%3)*0.13,32+i);
        for (i in 0...3) {
            var x=-12+i*6.0;
            block(x-1.06,0,16.73,x+1.06,0.36,17.88,Ink.PLASTER,true,true);
            plane(x-0.97,0.367,17.81,1.94,0,0,0,0,-1.01,Ink.EARTH);
            for (j in 0...5) leaves(x-0.75+j*0.36,0.44,17.21+0.16*Math.sin(j*2),0.65,0.65,j);
        }
        block(-8.4,0,18.45,-2.8,2.88,18.68,Ink.PLASTER,true,true);
        plane(-2.98,0.2,18.439,-5.24,0,0,0,2.46,0,Ink.MURAL);
    }
    function ridge(x:Float,layer:Int):Float {
        return (layer==0 ? 5.2 : 2.7)+(layer==0 ? 2.1 : 0.9)*Math.sin(x*0.076+layer*2)
            +1.12*Math.cos(x*0.19+layer)+0.5*Math.sin(x*0.31);
    }
    function tree(x:Float,z:Float,s:Float,seed:Int):Void {
        var h=(4.4+1.65*SchoolMath.noise(seed,1))*s;
        rod(x,0,z,x+0.15,h*0.82,z-0.1,0.22*s,Ink.BARK,6);
        for (j in 0...6) {
            var a=j*2.399+seed;
            var k=(j==5 ? 0.22 : 1.22)*s;
            var cx=x+Math.cos(a)*k; var cz=z+Math.sin(a)*k;
            var cy=h*(j==5 ? 1.04 : (0.72+SchoolMath.noise(seed,j)*0.15));
            rod(x,h*0.46,z,cx,cy,cz,0.082*s,Ink.BARK);
            leaves(cx,cy,cz,3.55*s,2.97*s,a);
        }
    }
    function leaves(x:Float,y:Float,z:Float,w:Float,h:Float,angle:Float):Void {
        for (j in 0...2) {
            var a=angle+j*Math.PI*0.5; var ux=Math.cos(a)*w; var uz=Math.sin(a)*w;
            plane(x-ux*0.5,y-h*0.49,z-uz*0.5,ux,0,uz,0,h,0,Ink.LEAF,true);
        }
    }

    function bakeLight():Void {
        for (f in faces) {
            // Rejilla adaptativa para luz solar suave, oclusión ambiental y lámparas.
            f.lu = Std.int(Math.max(1, Math.min(36, Math.ceil(f.width / 0.72))));
            f.lv = Std.int(Math.max(1, Math.min(40, Math.ceil(f.height / 0.72))));
            if (f.width < 0.25 || f.height < 0.22 || f.m == Ink.LEAF) {
                f.lu = 1; f.lv = 1;
            }
            var total = (f.lu + 1) * (f.lv + 1);
            f.sunVis = new Vector<Float>(total);
            f.skyAO = new Vector<Float>(total);
            f.lampE = new Vector<Float>(total);
            var a = f.p[0]; var b = f.p[1]; var d = f.p[3];
            for (iy in 0...(f.lv + 1)) for (ix in 0...(f.lu + 1)) {
                var u = 0.012 + 0.976 * ix / f.lu;
                var v = 0.012 + 0.976 * iy / f.lv;
                var x = a.x + (b.x - a.x) * u + (d.x - a.x) * v + f.nx * 0.035;
                var y = a.y + (b.y - a.y) * u + (d.y - a.y) * v + f.ny * 0.035;
                var z = a.z + (b.z - a.z) * u + (d.z - a.z) * v + f.nz * 0.035;
                var idx = iy * (f.lu + 1) + ix;
                bakeSample(f, x, y, z, idx);
            }
        }
    }
    function bakeSample(f:SchoolFace, x:Float, y:Float, z:Float, idx:Int):Void {
        if (f.m == Ink.LAMP) {
            f.sunVis[idx] = 1.0; f.skyAO[idx] = 1.0; f.lampE[idx] = 1.0;
            return;
        }
        if (f.m == Ink.FAR_HILL || f.m == Ink.NEAR_HILL) {
            f.sunVis[idx] = 0.68; f.skyAO[idx] = 0.92; f.lampE[idx] = 0.0;
            return;
        }
        if (f.m == Ink.GRASS) {
            f.sunVis[idx] = 0.56; f.skyAO[idx] = 0.85; f.lampE[idx] = 0.0;
            return;
        }
        if (f.m == Ink.LEAF) {
            f.sunVis[idx] = 0.45 + SchoolMath.limit((y - 1.2) * 0.042, 0, 0.30);
            f.skyAO[idx] = 0.72 + SchoolMath.limit((y - 0.8) * 0.03, 0, 0.22);
            f.lampE[idx] = 0.0;
            return;
        }
        // 4 rayos PCF hacia el sol para bordes de sombra más suaves.
        var sky = true;
        var s0 = true; var s1 = true; var s2 = true; var s3 = true;
        var nearWall = 1.44;
        var aoAccum = 0.0;
        for (b in blockers) {
            if (b.x0 > x + 2.4 || b.z0 > z + 2.4 || b.y1 < y - 0.9) continue;
            if (x > b.x0 && x < b.x1 && z > b.z0 && z < b.z1 && b.y0 > y && b.y0 - y < 11.5) sky = false;
            if (s0 && b.casts(x, y, z, -1.111, 1.220, -2.500)) s0 = false;
            if (s1 && b.casts(x, y, z, -1.330, 1.120, -2.040)) s1 = false;
            if (s2 && b.casts(x, y, z, -1.180, 1.310, -2.280)) s2 = false;
            if (s3 && b.casts(x, y, z, -1.260, 1.070, -2.180)) s3 = false;
            var dx = Math.max(0, Math.max(b.x0 - x, x - b.x1));
            var dy = Math.max(0, Math.max(b.y0 - y, y - b.y1));
            var dz = Math.max(0, Math.max(b.z0 - z, z - b.z1));
            var d2 = dx * dx + dy * dy + dz * dz;
            if (d2 > 0.004) {
                if (d2 < nearWall) nearWall = d2;
                if (d2 < 0.85) aoAccum += (0.85 - d2) * 0.20;
            }
        }
        var direct = Math.max(0, -0.65 * f.nx + 0.67 * f.ny - 0.36 * f.nz);
        var sunCount = (s0 ? 0.25 : 0) + (s1 ? 0.25 : 0) + (s2 ? 0.25 : 0) + (s3 ? 0.25 : 0);
        var sun = direct * sunCount;
        var ao = 0.42 + 0.14 * (f.ny + 1.0) + 0.24 * (sky ? 1.0 : 0.24)
            + 0.18 * (Math.sqrt(nearWall) / 1.2) - Math.min(0.28, aoAccum);
        if (f.m == Ink.TILE && f.ny > 0.95 && x > 5.75 && x < 9.55) {
            var edge = Math.min(x - 5.75, 9.55 - x);
            ao -= 0.19 * Math.exp(-edge * 3.8);
        }
        if (f.m == Ink.GLASS || f.m == Ink.PANE) {
            ao += 0.16;
            sun = Math.max(sun, 0.22);
        }
        // Contribución cálida de las lámparas de techo cercanas (activa sobre todo de noche).
        var lampSum = 0.0;
        for (lp in lamps) {
            var lx = lp.x - x;
            var ly = lp.y - y;
            var lz = lp.z - z;
            var dist2 = lx * lx + ly * ly + lz * lz;
            if (dist2 > 36.0) continue;
            var dist = Math.sqrt(Math.max(0.08, dist2));
            var ndotl = (lx * f.nx + ly * f.ny + lz * f.nz) / dist;
            if (ndotl <= 0.05 && !f.doubleSided) continue;
            var falloff = 1.0 / (1.0 + dist2 * 0.26);
            var weight = f.doubleSided ? Math.max(0.25, Math.abs(ndotl)) : ndotl;
            lampSum += falloff * weight * 1.15;
        }
        f.sunVis[idx] = SchoolMath.limit(sun, 0.0, 1.0);
        f.skyAO[idx] = SchoolMath.limit(ao, 0.18, 1.0);
        f.lampE[idx] = SchoolMath.limit(lampSum, 0.0, 1.25);
    }

    public function ground(x:Float,z:Float,maxTop:Float):Float {
        var best=-1000.0;
        for (b in floors) {
            if (x>=b.x0-0.001 && x<=b.x1+0.001 && z>=b.z0-0.001 && z<=b.z1+0.001
                && b.y1<=maxTop && b.y1>best) best=b.y1;
        }
        return best;
    }
}

private class SchoolWalker {
    static inline var RADIUS:Float=0.21;
    static inline var HEIGHT:Float=1.62;
    var scene:SchoolScene;
    public var x:Float=0; public var y:Float=0; public var z:Float=0;
    public var yaw:Float=0; public var pitch:Float=0; public var fov:Float=59;
    var vy:Float=0; var onGround:Bool=true;
    var eyeBase:Float=0; var phase:Float=0; var sway:Float=0; var baseRoll:Float=0;
    public function new(scene:SchoolScene) { this.scene=scene; place(0); }

    public function place(i:Int):Void {
        var level:Float=0;
        switch (i) {
            case 1: x=7.73; z=-10.50; level=3.4; yaw=0.045; pitch=-0.082;
            case 2: x=-4.45; z=-14.68; level=3.4; yaw=-0.14; pitch=-0.24;
            case 3: x=10.31; z=3.10; level=3.4; yaw=2.35; pitch=-0.09;
            case 4: x=7.48; z=-8.50; level=0; yaw=-0.12; pitch=-0.08;
            case 5: x=9.61; z=17.43; level=0; yaw=0.77; pitch=-0.05;
            default: x=8.78; z=-15.04; level=6.8; yaw=Math.PI-0.035; pitch=-0.35;
        }
        baseRoll=i==1 ? -0.023 : (i==0 ? 0.018 : (i==2 ? -0.014 : 0.008));
        y=scene.ground(x,z,level+0.05);
        vy=0; onGround=true; eyeBase=y; phase=0; sway=0; fov=59;
    }
    public inline function eye():Float { return eyeBase+HEIGHT+Math.sin(phase)*sway; }
    public inline function roll():Float { return baseRoll+Math.cos(phase*0.5)*sway*0.30; }
    public inline function viewX():Float { return x+Math.cos(yaw)*Math.sin(phase*0.5)*sway*0.55; }
    public inline function viewZ():Float { return z-Math.sin(yaw)*Math.sin(phase*0.5)*sway*0.55; }
    function tryMove(nx:Float,nz:Float):Void {
        var floor=scene.ground(nx,nz,y+0.205);
        if (floor< -900 || (onGround && y-floor>0.30)) return;
        var feet=onGround ? floor : y;
        for (b in scene.solids) {
            if (feet+HEIGHT>b.y0+0.015 && feet+0.045<b.y1 && b.overlaps(nx,nz,RADIUS)) return;
        }
        x=nx; z=nz;
        if (onGround) y=floor;
    }
    public function advance(forward:Float,right:Float,run:Bool,jump:Bool,dt:Float):Void {
        var oldX=x; var oldZ=z;
        var len=Math.sqrt(forward*forward+right*right);
        if (len>0.001) {
            var speed=(run ? 4.65 : 2.85)*dt/len;
            var sy=Math.sin(yaw); var cy=Math.cos(yaw);
            var dx=(sy*forward+cy*right)*speed; var dz=(cy*forward-sy*right)*speed;
            var steps=Std.int(Math.max(1,Math.ceil(Math.max(Math.abs(dx),Math.abs(dz))/0.10)));
            for (i in 0...steps) {
                tryMove(x+dx/steps,z); tryMove(x,z+dz/steps);
            }
        }
        if (jump && onGround) { vy=4.55; onGround=false; }
        if (!onGround) {
            var oldY=y;
            vy-=12.4*dt; y+=vy*dt;
            if (vy>0) {
                for (b in scene.solids) if (b.overlaps(x,z,RADIUS) && oldY+HEIGHT<=b.y0+0.005 && y+HEIGHT>=b.y0) {
                    y=b.y0-HEIGHT-0.005; vy=0;
                }
                // La cara inferior de los peldaños también detiene un salto.
                for (f in scene.floors) if (f.overlaps(x,z,RADIUS) && oldY+HEIGHT<f.y1-0.16 && y+HEIGHT>=f.y1-0.16) {
                    y=f.y1-0.165-HEIGHT; vy=0;
                }
            }
            var landing=scene.ground(x,z,oldY+0.205);
            if (vy<=0 && y<=landing) { y=landing; vy=0; onGround=true; }
        }
        var dx=x-oldX; var dz=z-oldZ; var distance=Math.sqrt(dx*dx+dz*dz);
        phase+=distance*5.4;
        var target=onGround && distance>0.0001 ? 0.024 : 0.0;
        sway+=(target-sway)*(1-Math.exp(-dt*14));
        eyeBase+=(y-eyeBase)*(1-Math.exp(-dt*(onGround ? 17 : 30)));
    }
}

private class SchoolClip {
    public var x:Float=0; public var y:Float=0; public var z:Float=0;
    public var u:Float=0; public var v:Float=0;
    public var sx:Float=0; public var sy:Float=0; public var q:Float=0;
    public var uq:Float=0; public var vq:Float=0;
    public function new() {}
    public inline function set(x:Float,y:Float,z:Float,u:Float,v:Float):Void {
        this.x=x; this.y=y; this.z=z; this.u=u; this.v=v;
    }
}

private class SchoolPainter {
    static inline var NEAR:Float = 0.09;
    static inline var BLOOM_DIV:Int = 4;
    public var pixels:openfl.Vector<UInt>;
    public var night:Bool = false;
    var depth:Vector<Float>;
    var materials:Array<SchoolPaint> = [];
    var scene:SchoolScene;
    var w:Int; var h:Int;
    var bw:Int; var bh:Int;
    var bloomR:Vector<Int>;
    var bloomG:Vector<Int>;
    var bloomB:Vector<Int>;
    var tmpR:Vector<Int>;
    var tmpG:Vector<Int>;
    var tmpB:Vector<Int>;
    var vigLUT:Vector<Int>;
    var camX:Float = 0; var camY:Float = 0; var camZ:Float = 0;
    var syaw:Float = 0; var cyaw:Float = 1; var sp:Float = 0; var cp:Float = 1; var focal:Float = 1;
    var lastYaw:Float = 0; var lastPitch:Float = 0; var lastFov:Float = 0; var lastRoll:Float = 0;
    var sr:Float = 0; var cr:Float = 1;
    var source:Array<SchoolClip> = []; var clipped:Array<SchoolClip> = [];
    // Dirección solar normalizada hacia la fuente de luz (-1.2, 1.2, -2.25).
    var sunDX:Float; var sunDY:Float; var sunDZ:Float;

    public function new(scene:SchoolScene, w:Int, h:Int) {
        this.scene = scene; this.w = w; this.h = h;
        pixels = new openfl.Vector<UInt>(w * h, true);
        depth = new Vector<Float>(w * h);
        bw = Std.int(Math.max(1, Math.ceil(w / BLOOM_DIV)));
        bh = Std.int(Math.max(1, Math.ceil(h / BLOOM_DIV)));
        bloomR = new Vector<Int>(bw * bh);
        bloomG = new Vector<Int>(bw * bh);
        bloomB = new Vector<Int>(bw * bh);
        tmpR = new Vector<Int>(bw * bh);
        tmpG = new Vector<Int>(bw * bh);
        tmpB = new Vector<Int>(bw * bh);
        vigLUT = new Vector<Int>(w * h);
        for (y in 0...h) {
            var ny = (y + 0.5) / h * 2.0 - 1.0;
            for (x in 0...w) {
                var nx = (x + 0.5) / w * 2.0 - 1.0;
                var d2 = nx * nx * 0.85 + ny * ny;
                var factor = 1.0 - SchoolMath.limit((d2 - 0.55) * 0.11, 0.0, 0.16);
                vigLUT[y * w + x] = Std.int(factor * 256);
            }
        }
        var sm = Math.sqrt(1.2 * 1.2 + 1.2 * 1.2 + 2.25 * 2.25);
        sunDX = -1.2 / sm; sunDY = 1.2 / sm; sunDZ = -2.25 / sm;
        for (i in 0...Ink.COUNT) materials.push(new SchoolPaint(i));
        for (i in 0...4) source.push(new SchoolClip());
        for (i in 0...6) clipped.push(new SchoolClip());
        setNight(false);
    }
    public function setNight(value:Bool):Void {
        night = value;
    }
    function sky():Void {
        var top = night ? 0x0C172E : 0x4E8EB8;
        var mid = night ? 0x1D3052 : 0x89BDD4;
        var horizon = night ? 0x3A4F73 : 0xF5E3C3;
        var sunColor = night ? 0xC8DCFA : 0xFFF2CC;
        var haloColor = night ? 0x6282B0 : 0xFFD99A;
        var cloudLit = night ? 0x344869 : 0xFFF6E6;
        var cloudShade = night ? 0x1F2E4C : 0xB8CEDA;
        var invFocal = 1.0 / focal;
        var hw = w * 0.5;
        var hh = h * 0.5;

        // Solo evaluamos nubes y sol cada 2px vertical/horizontal? No, directo con paso suave:
        for (row in 0...h) {
            var ry = (hh - (row + 0.5)) * invFocal;
            var start = row * w;
            for (col in 0...w) {
                var rx = ((col + 0.5) - hw) * invFocal;
                // Rotación inversa cámara -> mundo (fija el cielo, nubes y sol en el mundo 3D).
                var right = rx * cr - ry * sr;
                var up = rx * sr + ry * cr;
                var wy = up * cp + sp;
                var flat = cp - up * sp;
                var wx = right * cyaw + flat * syaw;
                var wz = flat * cyaw - right * syaw;
                var invLen = 1.0 / Math.sqrt(wx * wx + wy * wy + wz * wz);
                wx *= invLen; wy *= invLen; wz *= invLen;

                var t = SchoolMath.limit(wy * 1.15 + 0.06, 0.0, 1.0);
                var skyCol = t < 0.35
                    ? SchoolMath.tint(horizon, mid, t / 0.35)
                    : SchoolMath.tint(mid, top, Math.sqrt((t - 0.35) / 0.65));

                // Nubes suaves en el plano del cielo (se bloquean en el horizonte).
                if (wy > 0.03) {
                    var cx = wx / (wy + 0.18) * 1.45;
                    var cz = wz / (wy + 0.18) * 1.45;
                    var c1 = SchoolMath.valueNoise(cx + 3.7, cz + 1.2);
                    var c2 = SchoolMath.valueNoise(cx * 2.15 + 8.1, cz * 2.15 - 2.4);
                    var density = c1 * 0.65 + c2 * 0.35;
                    var cloudAlpha = SchoolMath.smoothstep(0.50, 0.80, density)
                        * SchoolMath.smoothstep(0.03, 0.18, wy)
                        * (night ? 0.35 : 0.72);
                    if (cloudAlpha > 0.01) {
                        var cShade = SchoolMath.tint(cloudShade, cloudLit, SchoolMath.limit((density - 0.45) * 2.2, 0, 1));
                        skyCol = SchoolMath.tint(skyCol, cShade, cloudAlpha);
                    }
                }

                // Sol / Luna y halo atmosférico (Mie glow).
                var dot = wx * sunDX + wy * sunDY + wz * sunDZ;
                if (dot > 0.65) {
                    var glow = (dot - 0.65) / 0.35;
                    skyCol = SchoolMath.tint(skyCol, haloColor, glow * glow * (night ? 0.32 : 0.48));
                    if (dot > 0.9965) {
                        var disk = SchoolMath.smoothstep(0.9965, 0.9988, dot);
                        skyCol = SchoolMath.tint(skyCol, sunColor, disk);
                    }
                }

                // Estrellas sutiles de noche.
                if (night && wy > 0.10) {
                    var sx = Math.floor(wx * 90 + 200);
                    var sz = Math.floor(wz * 90 + 200);
                    var sy = Math.floor(wy * 90 + 200);
                    var star = SchoolMath.noise(sx + sy * 17, sz + sy * 31);
                    if (star > 0.996) {
                        var bright = SchoolMath.limit((wy - 0.10) * 3.0, 0, 1) * ((star - 0.996) * 250.0);
                        skyCol = SchoolMath.tint(skyCol, 0xDCEAFF, bright);
                    }
                }

                pixels[start + col] = 0xFF000000 | skyCol;
                depth[start + col] = 0.0;
            }
        }
    }
    public function viewChanged(view:SchoolWalker):Bool {
        return Math.abs(camX-view.viewX())+Math.abs(camY-view.eye())+Math.abs(camZ-view.viewZ())>0.0001
            || view.yaw!=lastYaw || view.pitch!=lastPitch || view.fov!=lastFov || Math.abs(view.roll()-lastRoll)>0.00002;
    }
    public function render(x:Float,y:Float,z:Float,yaw:Float,pitch:Float,fov:Float,roll:Float=0):Void {
        lastYaw=yaw; lastPitch=pitch; lastFov=fov; lastRoll=roll;
        sr=Math.sin(roll); cr=Math.cos(roll);
        camX=x; camY=y; camZ=z; syaw=Math.sin(yaw); cyaw=Math.cos(yaw);
        sp=Math.sin(pitch); cp=Math.cos(pitch); focal=0.5*h/Math.tan(fov*Math.PI/360.0);
        sky();
        for (f in scene.faces) drawFace(f);
        postProcess();
    }
    function postProcess():Void {
        // 1) Downsample de altas luces y lámparas al buffer de bloom (w/4 x h/4).
        var thresh = night ? 165 : 226;
        var bCount = bw * bh;
        for (i in 0...bCount) { bloomR[i] = 0; bloomG[i] = 0; bloomB[i] = 0; }
        for (by in 0...bh) {
            var sy = by * BLOOM_DIV;
            var ey = sy + BLOOM_DIV;
            if (ey > h) ey = h;
            for (bx in 0...bw) {
                var sx = bx * BLOOM_DIV;
                var ex = sx + BLOOM_DIV;
                if (ex > w) ex = w;
                var sr0 = 0; var sg0 = 0; var sb0 = 0; var cnt = 0;
                for (yy in sy...ey) {
                    var row = yy * w;
                    for (xx in sx...ex) {
                        var c = pixels[row + xx];
                        var r = (c >> 16) & 255;
                        var g = (c >> 8) & 255;
                        var b = c & 255;
                        var lum = (r * 77 + g * 150 + b * 29) >> 8;
                        if (lum > thresh) {
                            var k = lum - thresh;
                            sr0 += (r * k) >> 7;
                            sg0 += (g * k) >> 7;
                            sb0 += (b * k) >> 7;
                        }
                        cnt++;
                    }
                }
                if (cnt > 0) {
                    var idx = by * bw + bx;
                    bloomR[idx] = Std.int(sr0 / cnt);
                    bloomG[idx] = Std.int(sg0 / cnt);
                    bloomB[idx] = Std.int(sb0 / cnt);
                }
            }
        }
        // 2) Blur separable rápido (horizontal + vertical, radio 2).
        for (by in 0...bh) {
            var row = by * bw;
            for (bx in 0...bw) {
                var ar = 0; var ag = 0; var ab = 0; var ws = 0;
                for (d in -2...3) {
                    var nx = bx + d;
                    if (nx < 0 || nx >= bw) continue;
                    var wt = 3 - (d < 0 ? -d : d);
                    var i = row + nx;
                    ar += bloomR[i] * wt; ag += bloomG[i] * wt; ab += bloomB[i] * wt; ws += wt;
                }
                var out = row + bx;
                tmpR[out] = Std.int(ar / ws);
                tmpG[out] = Std.int(ag / ws);
                tmpB[out] = Std.int(ab / ws);
            }
        }
        for (by in 0...bh) {
            for (bx in 0...bw) {
                var ar = 0; var ag = 0; var ab = 0; var ws = 0;
                for (d in -2...3) {
                    var ny = by + d;
                    if (ny < 0 || ny >= bh) continue;
                    var wt = 3 - (d < 0 ? -d : d);
                    var i = ny * bw + bx;
                    ar += tmpR[i] * wt; ag += tmpG[i] * wt; ab += tmpB[i] * wt; ws += wt;
                }
                var out = by * bw + bx;
                bloomR[out] = Std.int(ar / ws);
                bloomG[out] = Std.int(ag / ws);
                bloomB[out] = Std.int(ab / ws);
            }
        }
        // 3) Composición final: bloom aditivo + viñeta suave.
        var bloomGain = night ? 1.05 : 0.42;
        for (y in 0...h) {
            var by = Std.int(y / BLOOM_DIV);
            if (by >= bh) by = bh - 1;
            var bRow = by * bw;
            var row = y * w;
            for (x in 0...w) {
                var idx = row + x;
                var c = pixels[idx];
                var r = (c >> 16) & 255;
                var g = (c >> 8) & 255;
                var b = c & 255;
                var bx = Std.int(x / BLOOM_DIV);
                if (bx >= bw) bx = bw - 1;
                var bi = bRow + bx;
                var br = bloomR[bi];
                var bg = bloomG[bi];
                var bb = bloomB[bi];
                if (br > 0 || bg > 0 || bb > 0) {
                    r += Std.int(br * bloomGain);
                    g += Std.int(bg * bloomGain);
                    b += Std.int(bb * bloomGain);
                }
                var v = vigLUT[idx];
                r = (r * v) >> 8;
                g = (g * v) >> 8;
                b = (b * v) >> 8;
                if (r > 255) r = 255;
                if (g > 255) g = 255;
                if (b > 255) b = 255;
                pixels[idx] = 0xFF000000 | (r << 16) | (g << 8) | b;
            }
        }
    }
    function drawFace(f:SchoolFace):Void {
        var dx=camX-f.cx; var dy=camY-f.cy; var dz=camZ-f.cz;
        if (!f.doubleSided && dx*f.nx+dy*f.ny+dz*f.nz<=0.00001) return;
        var nearCount=0; var failLeft=0; var failRight=0; var failTop=0; var failBottom=0;
        for (i in 0...4) {
            var p=f.p[i]; var a=source[i];
            var wx=p.x-camX; var wy=p.y-camY; var wz=p.z-camZ;
            var flat=wx*syaw+wz*cyaw;
            var right=wx*cyaw-wz*syaw; var up=wy*cp-flat*sp;
            a.set(right*cr+up*sr,up*cr-right*sr,flat*cp+wy*sp,
                (i==1 || i==2) ? 1 : 0, i>=2 ? 1 : 0);
            if (a.z<NEAR) nearCount++;
            if (a.x*focal < -w*0.5*a.z) failLeft++;
            if (a.x*focal >  w*0.5*a.z) failRight++;
            if (a.y*focal < -h*0.5*a.z) failBottom++;
            if (a.y*focal >  h*0.5*a.z) failTop++;
        }
        if (nearCount==4 || failLeft==4 || failRight==4 || failTop==4 || failBottom==4) return;
        var poly=source; var count=4;
        if (nearCount>0) {
            count=0;
            var prev=source[3];
            for (i in 0...4) {
                var cur=source[i];
                if ((prev.z>=NEAR)!=(cur.z>=NEAR)) {
                    var t=(NEAR-prev.z)/(cur.z-prev.z);
                    clipped[count++].set(SchoolMath.mix(prev.x,cur.x,t),SchoolMath.mix(prev.y,cur.y,t),NEAR,
                        SchoolMath.mix(prev.u,cur.u,t),SchoolMath.mix(prev.v,cur.v,t));
                }
                if (cur.z>=NEAR) clipped[count++].set(cur.x,cur.y,cur.z,cur.u,cur.v);
                prev=cur;
            }
            poly=clipped;
        }
        for (i in 0...count) {
            var a=poly[i]; a.q=1.0/a.z;
            a.sx=w*0.5+a.x*focal*a.q; a.sy=h*0.5-a.y*focal*a.q;
            a.uq=a.u*a.q; a.vq=a.v*a.q;
        }
        for (i in 1...(count-1)) triangle(f,poly[0],poly[i],poly[i+1]);
    }
    inline function sampleGrid(arr:Vector<Float>, f:SchoolFace, u:Float, v:Float):Float {
        var lu = SchoolMath.limit(u, 0, 0.999999) * f.lu;
        var lv = SchoolMath.limit(v, 0, 0.999999) * f.lv;
        var ix = Std.int(lu); var iy = Std.int(lv);
        var tx = lu - ix; var ty = lv - iy;
        var stride = f.lu + 1; var i = iy * stride + ix;
        var a = SchoolMath.mix(arr[i], arr[i + 1], tx);
        var b = SchoolMath.mix(arr[i + stride], arr[i + stride + 1], tx);
        return SchoolMath.mix(a, b, ty);
    }
    // Reflejo difuso de las aberturas: cambia con la posición de la cámara.
    function sheen(f:SchoolFace,u:Float,v:Float):Int {
        var a=f.p[0]; var b=f.p[1]; var d=f.p[3];
        var x=a.x+(b.x-a.x)*u+(d.x-a.x)*v;
        var z=a.z+(b.z-a.z)*u+(d.z-a.z)*v;
        var dx=x-camX; var dz=z-camZ; var eyeH=camY-a.y;
        if (eyeH<0.05) return 0;
        if (f.m==Ink.COURT) {
            if (Math.abs(dz)<0.01) return 0;
            var t=((dz>0 ? 18.7 : -13.3)-z)/dz;
            if (t<=0) return 0;
            var rayH=eyeH*t;
            return Std.int(34*SchoolMath.limit(1-Math.abs(rayH-2.6)/3.0,0,1));
        }
        if (Math.abs(dx)<0.01) return 0;
        var wall=x>9.78 ? 16.3 : (dx<0 ? 5.8 : 9.55);
        var t=(wall-x)/dx;
        if (t<=0) return 0;
        var rise=eyeH*t; var hitZ=z+dz*t;
        var low=wall<6 || wall>16 ? 1.02 : 2.2;
        var high=wall<6 ? 3.18 : 2.76;
        var band=SchoolMath.limit((rise-low+0.30)/0.68,0,1)*SchoolMath.limit((high+0.24-rise)/0.54,0,1);
        var rhythm=0.72+0.28*Math.cos(hitZ*1.047);
        return Std.int(58*band*rhythm);
    }
    function triangle(f:SchoolFace,a:SchoolClip,b:SchoolClip,c:SchoolClip):Void {
        var swap:SchoolClip;
        if (a.sy>b.sy) { swap=a; a=b; b=swap; }
        if (b.sy>c.sy) { swap=b; b=c; c=swap; }
        if (a.sy>b.sy) { swap=a; a=b; b=swap; }
        var dx1=b.sx-a.sx; var dy1=b.sy-a.sy; var dx2=c.sx-a.sx; var dy2=c.sy-a.sy;
        var det=dx1*dy2-dx2*dy1;
        if (Math.abs(det)<0.00001 || dy2<=0) return;
        var q1=b.q-a.q; var q2=c.q-a.q; var u1=b.uq-a.uq; var u2=c.uq-a.uq;
        var v1=b.vq-a.vq; var v2=c.vq-a.vq;
        var qx=(q1*dy2-q2*dy1)/det; var qy=(dx1*q2-dx2*q1)/det;
        var ux=(u1*dy2-u2*dy1)/det; var uy=(dx1*u2-dx2*u1)/det;
        var vx=(v1*dy2-v2*dy1)/det; var vy=(dx1*v2-dx2*v1)/det;
        var longSlope=dx2/dy2; var shortA=dy1>0 ? dx1/dy1 : 0.0;
        var shortB=c.sy>b.sy ? (c.sx-b.sx)/(c.sy-b.sy) : 0.0;
        var startY=Std.int(Math.max(0,Math.ceil(a.sy-0.5)));
        var endY=Std.int(Math.min(h,Math.ceil(c.sy-0.5)));
        var mat=materials[f.m];
        var polished=(f.m==Ink.TILE || f.m==Ink.COURT) && f.ny>0.9;
        var reflected=night ? 0xFF7D99B5 : 0xFFEBF0E2;
        var air=night ? 0xFF3A4F73 : 0xFFCADBD8;
        var texBase:Float = Ink.SIZE;
        var isLamp = f.m == Ink.LAMP;
        var lampColor = night ? 0xFFFFD88E : 0xFFFFF8DC;
        var isLeaf = f.m == Ink.LEAF;
        var bounceBias = f.ny < -0.2 ? 0.06 : 0.0;

        for (row in startY...endY) {
            var py=row+0.5; var ry=py-a.sy;
            var left=a.sx+ry*longSlope;
            var right=py<b.sy ? a.sx+ry*shortA : b.sx+(py-b.sy)*shortB;
            var begin=Std.int(Math.max(0,Math.ceil(Math.min(left,right)-0.5)));
            var stop=Std.int(Math.min(w,Math.ceil(Math.max(left,right)-0.5)));
            if (begin>=stop) continue;
            var rx=begin+0.5-a.sx;
            var q=a.q+qx*rx+qy*ry; var uq=a.uq+ux*rx+uy*ry; var vq=a.vq+vx*rx+vy*ry;
            var at=row*w+begin;
            var remaining=stop-begin;
            while (remaining>0) {
                var n=remaining>6 ? 6 : remaining;
                var nextQ=q+qx*n;
                var visible=false;
                for (j in 0...n) if (q+qx*j>depth[at+j]) { visible=true; break; }
                if (!visible) { at+=n; q=nextQ; uq+=ux*n; vq+=vx*n; remaining-=n; continue; }
                var u=uq/q; var v=vq/q;
                var endU=(uq+ux*n)/Math.max(0.000001,nextQ);
                var endV=(vq+vx*n)/Math.max(0.000001,nextQ);
                var du=(endU-u)/n; var dv=(endV-v)/n;
                var rho=texBase*Math.max(f.us*(Math.abs(du)+Math.abs((uy-u*qy)/q)),
                    f.vs*(Math.abs(dv)+Math.abs((vy-v*qy)/q)));
                var lod = rho > 64 ? 6 : (rho > 32 ? 5 : (rho > 16 ? 4 : (rho > 8 ? 3 : (rho > 4 ? 2 : (rho > 2.0 ? 1 : 0)))));
                var side = Ink.SIZE >> lod; var mask = side - 1; var tex = mat.levels[lod];
                var tu = (u * f.us + 2.0) * side; var tv = (v * f.vs + 2.0) * side;
                var soft = rho < 2.2 && !isLeaf;
                var shine = polished ? sheen(f, u + du * n * 0.5, v + dv * n * 0.5) : 0;
                var stepU = du * f.us * side; var stepV = dv * f.vs * side;

                // Iluminación cromática interpolada suavemente por tramo (sin bandas de 5 bits).
                var s0 = sampleGrid(f.sunVis, f, u, v);
                var ds = (sampleGrid(f.sunVis, f, endU, endV) - s0) / n;
                var a0 = sampleGrid(f.skyAO, f, u, v);
                var da = (sampleGrid(f.skyAO, f, endU, endV) - a0) / n;
                var l0 = sampleGrid(f.lampE, f, u, v);
                var dl = (sampleGrid(f.lampE, f, endU, endV) - l0) / n;

                // Ganancias RGB por píxel: sol cálido + relleno azul cielo + lámparas nocturnas.
                var mr0:Float; var mg0:Float; var mb0:Float;
                var dmr:Float; var dmg:Float; var dmb:Float;
                if (night) {
                    mr0 = (0.14 * a0 + 0.10 * s0 + 0.92 * l0) * 256;
                    mg0 = (0.19 * a0 + 0.13 * s0 + 0.66 * l0) * 256;
                    mb0 = (0.34 * a0 + 0.20 * s0 + 0.34 * l0) * 256;
                    dmr = (0.14 * da + 0.10 * ds + 0.92 * dl) * 256;
                    dmg = (0.19 * da + 0.13 * ds + 0.66 * dl) * 256;
                    dmb = (0.34 * da + 0.20 * ds + 0.34 * dl) * 256;
                } else {
                    mr0 = (0.34 * a0 + bounceBias + 0.78 * s0 + 0.08 * l0) * 256;
                    mg0 = (0.41 * a0 + bounceBias * 0.8 + 0.69 * s0 + 0.06 * l0) * 256;
                    mb0 = (0.52 * a0 + 0.48 * s0 + 0.03 * l0) * 256;
                    dmr = (0.34 * da + 0.78 * ds + 0.08 * dl) * 256;
                    dmg = (0.41 * da + 0.69 * ds + 0.06 * dl) * 256;
                    dmb = (0.52 * da + 0.48 * ds + 0.03 * dl) * 256;
                }

                var reciprocal = q;
                // Niebla exponencial suave en escala 0..256 (sin saltos/bandas horizontales).
                var dist = 1.0 / Math.max(0.0001, q);
                var fogF = dist > 10.0 ? (1.0 - Math.exp(-(dist - 10.0) * (night ? 0.017 : 0.012))) : 0.0;
                var haze = Std.int(SchoolMath.limit(fogF * (night ? 140 : 120), 0, 145));

                for (j in 0...n) {
                    if (reciprocal > depth[at]) {
                        var tx = Std.int(tu); var ty = Std.int(tv);
                        var address = (ty & mask) * side + (tx & mask);
                        var col = tex[address];
                        if (col >= 0) {
                            depth[at] = reciprocal;
                            if (isLamp) {
                                var lc = haze > 0 ? SchoolMath.glaze256(lampColor, air, haze >> 1) : lampColor;
                                pixels[at] = lc;
                            } else {
                                var mr = Std.int(mr0); var mg = Std.int(mg0); var mb = Std.int(mb0);
                                var finalColor = SchoolMath.shadeRGB(col, mr, mg, mb);
                                if (soft) {
                                    var kx = Std.int((tu - tx) * 256);
                                    var ky = Std.int((tv - ty) * 256);
                                    var nextX = (tx + 1) & mask;
                                    var nextY = ((ty + 1) & mask) * side;
                                    var c10 = tex[(ty & mask) * side + nextX];
                                    var c01 = tex[nextY + (tx & mask)];
                                    var c11 = tex[nextY + nextX];
                                    if (c10 >= 0 && c01 >= 0 && c11 >= 0) {
                                        var topC = SchoolMath.glaze256(finalColor, SchoolMath.shadeRGB(c10, mr, mg, mb), kx);
                                        var botC = SchoolMath.glaze256(SchoolMath.shadeRGB(c01, mr, mg, mb), SchoolMath.shadeRGB(c11, mr, mg, mb), kx);
                                        finalColor = SchoolMath.glaze256(topC, botC, ky);
                                    }
                                }
                                if (shine > 0) finalColor = SchoolMath.glaze256(finalColor, reflected, shine);
                                if (haze > 0) finalColor = SchoolMath.glaze256(finalColor, air, haze);
                                pixels[at] = finalColor;
                            }
                        }
                    }
                    at++; reciprocal += qx; tu += stepU; tv += stepV;
                    mr0 += dmr; mg0 += dmg; mb0 += dmb;
                }
                q=nextQ; uq+=ux*n; vq+=vx*n; remaining-=n;
            }
        }
    }
}
