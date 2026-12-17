package map.components;

import flixel.FlxG;
import flixel.FlxSprite;
import openfl.display.Graphics;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;

private enum Aviso {
    Logro(nombre:String, detalle:String);
    Mensaje(remitente:String, contenido:String);
}

/**
 * Avisos superpuestos al mapa de VS 7°A. Ruta: source/map/components/MapNotifications.hx.
 *
 * MapComponents crea los avisos y los dibuja encima del HUD.
 * Desde el evento que corresponda:
 *     componentes.avisos.logro("primer_dialogo", "Rompiste el hielo", "Hablaste con un compañero.");
 *     componentes.avisos.mensaje("Alison", "Te espero en el patio.");
 *
 * Un identificador de logro se anuncia una vez por instancia. El sistema de
 * guardado del juego puede usar los mismos identificadores entre partidas.
 */
class MapNotifications extends FlxSprite {
    static inline var ANCHO_LOGRO:Int = 366;
    static inline var ANCHO_MENSAJE:Int = 318;
    static inline var ALTO_MAX:Int = 164;
    static inline var DENSIDAD:Int = 2;
    static inline var ENTRADA:Float = 0.26;
    static inline var SALIDA:Float = 0.22;
    static inline var FUENTE:String = #if windows "Segoe UI" #elseif html5 "Arial" #else "_sans" #end;

    var pendientes:List<Aviso> = new List();
    var anunciados:Map<String, Bool> = new Map();
    var actual:Null<Aviso>;
    var esLogro:Bool = false;
    var edad:Float = 0;
    var duracion:Float = 0;
    var ancho:Float = 0;
    var alto:Float = 0;
    var escalaAplicada:Float = -1;
    var matriz = new Matrix(DENSIDAD, 0, 0, DENSIDAD);

    public function new() {
        super();
        makeGraphic((ANCHO_LOGRO + 4) * DENSIDAD, (ALTO_MAX + 4) * DENSIDAD, 0x00000000, true);
        moves = false;
        scrollFactor.set(0, 0);
        antialiasing = true;
        visible = false;
        alpha = 0;
    }

    /** Devuelve true si se aceptó el logro. Usa un id estable incluso si cambia el texto. */
    public function logro(id:String, nombre:String, detalle:String = ""):Bool {
        id = limpiar(id);
        nombre = limpiar(nombre);
        if (id == "" || nombre == "" || anunciados.exists(id)) return false;
        anunciados.set(id, true);
        encolar(Logro(nombre, limpiar(detalle)));
        return true;
    }

    /** Muestra el remitente arriba y el mensaje debajo. Los mensajes pueden repetirse. */
    public function mensaje(remitente:String, contenido:String):Bool {
        remitente = limpiar(remitente);
        contenido = limpiar(contenido);
        if (remitente == "" || contenido == "") return false;
        encolar(Mensaje(remitente, contenido));
        return true;
    }

    static function limpiar(s:String):String {
        if (s == null) return "";
        return StringTools.trim(StringTools.replace(StringTools.replace(s, "\r\n", "\n"), "\r", "\n"));
    }

    function encolar(aviso:Aviso):Void {
        if (actual == null) mostrar(aviso);
        else pendientes.add(aviso);
    }

    function mostrar(aviso:Null<Aviso>):Void {
        actual = aviso;
        visible = aviso != null;
        edad = 0;
        alpha = 0;
        if (aviso == null) return;

        var panel = new Sprite();
        var caracteres:Int;
        switch (aviso) {
            case Logro(nombre, detalle):
                esLogro = true;
                ancho = ANCHO_LOGRO;
                texto(panel, "LOGRO DESBLOQUEADO", 77, 14, ancho - 98, 11, 0x9AE9AC, true, 1);
                var titulo = texto(panel, nombre, 77, 31, ancho - 98, 21, 0xF8FFF9, true, 2);
                var pie = 31 + titulo.textHeight;
                if (detalle != "") {
                    var cuerpo = texto(panel, detalle, 77, pie + 4, ancho - 98, 14, 0xD2E2D7, false, 2);
                    pie += 4 + cuerpo.textHeight;
                }
                alto = Math.ceil(Math.max(72, pie + 14));
                fondo(panel.graphics, 0x13281D, 0x477956, 44);
                trofeo(panel.graphics, 38, alto * 0.5);
                caracteres = nombre.length + detalle.length;
            case Mensaje(remitente, contenido):
                esLogro = false;
                ancho = ANCHO_MENSAJE;
                texto(panel, remitente, 53, 15, ancho - 69, 15, 0xB4DBFF, true, 1);
                var cuerpo = texto(panel, contenido, 16, 48, ancho - 34, 17, 0xF5F8FF, false, 4);
                alto = Math.ceil(Math.max(80, 48 + cuerpo.textHeight + 15));
                fondo(panel.graphics, 0x202732, 0x586679, 14);
                bocadillo(panel.graphics);
                caracteres = contenido.length;
        }
        duracion = ENTRADA + Math.min(8.0, Math.max(3.2, 2.0 + caracteres / 17.0)) + SALIDA;
        pixels.lock();
        pixels.fillRect(pixels.rect, 0x00000000);
        pixels.draw(panel, matriz);
        pixels.unlock();
        dirty = true;
        colocar();
    }

    override public function update(elapsed:Float):Void {
        super.update(elapsed);
        if (actual == null) return;
        edad += Math.max(0, elapsed);
        if (edad >= duracion) {
            // El siguiente conserva todo su tiempo de lectura tras una pausa larga.
            mostrar(pendientes.pop());
            return;
        }
        colocar();
    }

    function colocar():Void {
        var w = FlxG.width;
        var h = FlxG.height;
        var unidadHud = Math.min(w / 1192.0, h / 670.0);
        var u = Math.min(Math.max(0.76, unidadHud), (w - 16) / (ancho + 4));
        u = Math.max(0.05, Math.min(u, (h - 12) / (alto + 4)));
        if (u != escalaAplicada) {
            escalaAplicada = u;
            scale.set(u / DENSIDAD, u / DENSIDAD);
            updateHitbox();
            origin.set(0, 0);
            offset.set(0, 0);
        }
        var destinoX = esLogro ? (w - ancho * u) / 2 : w - (ancho + 16) * u;
        var baseHud = (esLogro ? 42 : 62) * unidadHud;
        var destinoY = h - baseHud - (alto + 18) * u;
        // En pantallas pequeñas, apartar la tarjeta de las barras de vida y cordura.
        var baseBarras = h * 0.822;
        var techoBarras = baseBarras - 93 * unidadHud;
        if (destinoX < 259 * unidadHud + 6 * u && destinoY < baseBarras && destinoY + alto * u > techoBarras)
            destinoY = techoBarras - (alto + 10) * u;
        destinoY = Math.max(2 * u, destinoY);

        var fase = Math.min(1.0, Math.min(edad / ENTRADA, (duracion - edad) / SALIDA));
        fase = Math.max(0, fase);
        alpha = fase * fase * (3 - 2 * fase);
        var fuera = 1 - alpha;
        x = Math.round(destinoX + (esLogro ? 0 : (ancho + 18) * u * fuera));
        y = Math.round(destinoY + (esLogro ? 12 * u * fuera : 0));
    }

    function fondo(g:Graphics, relleno:Int, borde:Int, curva:Float):Void {
        g.beginFill(0x07100C, 0.32);
        g.drawRoundRect(2, 3, ancho, alto, curva, curva);
        g.endFill();
        g.lineStyle(1, borde, 0.95);
        g.beginFill(relleno, 0.97);
        g.drawRoundRect(1, 1, ancho - 1, alto - 1, curva, curva);
        g.endFill();
        g.lineStyle();
    }

    static function trofeo(g:Graphics, cx:Float, cy:Float):Void {
        var blanco = 0xF1FFF3;
        g.lineStyle(1.2, 0x67C485);
        g.beginFill(0x1E5735);
        g.drawCircle(cx, cy, 22);
        g.endFill();
        g.lineStyle(2, blanco);
        g.moveTo(cx - 7, cy - 6);
        g.lineTo(cx - 12, cy - 6);
        g.curveTo(cx - 12, cy + 1, cx - 6, cy + 1);
        g.moveTo(cx + 7, cy - 6);
        g.lineTo(cx + 12, cy - 6);
        g.curveTo(cx + 12, cy + 1, cx + 6, cy + 1);
        g.lineStyle();
        g.beginFill(blanco);
        g.moveTo(cx - 8, cy - 9);
        g.lineTo(cx + 8, cy - 9);
        g.curveTo(cx + 8, cy + 2, cx + 1.5, cy + 4);
        g.lineTo(cx + 1.5, cy + 8);
        g.lineTo(cx + 5, cy + 9);
        g.lineTo(cx + 5, cy + 11);
        g.lineTo(cx - 5, cy + 11);
        g.lineTo(cx - 5, cy + 9);
        g.lineTo(cx - 1.5, cy + 8);
        g.lineTo(cx - 1.5, cy + 4);
        g.curveTo(cx - 8, cy + 2, cx - 8, cy - 9);
        g.endFill();
    }

    static function bocadillo(g:Graphics):Void {
        g.beginFill(0x334E69);
        g.drawRoundRect(16, 10, 28, 28, 9, 9);
        g.endFill();
        g.lineStyle(1.7, 0xC7E6FF);
        g.moveTo(24, 17);
        g.lineTo(36, 17);
        g.curveTo(38, 17, 38, 19);
        g.lineTo(38, 25);
        g.curveTo(38, 27, 36, 27);
        g.lineTo(30, 27);
        g.lineTo(25, 31);
        g.lineTo(25, 27);
        g.lineTo(23, 27);
        g.lineTo(23, 19);
        g.curveTo(23, 17, 24, 17);
        g.lineStyle();
        g.beginFill(0xC7E6FF);
        for (i in 0...3) g.drawCircle(27 + i * 3.4, 22, 0.85);
        g.endFill();
    }

    static function texto(panel:Sprite, valor:String, x:Float, y:Float, ancho:Float,
            tam:Int, color:Int, negrita:Bool, lineas:Int):TextField {
        var campo = new TextField();
        campo.selectable = false;
        campo.mouseEnabled = false;
        campo.defaultTextFormat = new TextFormat(FUENTE, tam, color, negrita);
        campo.width = ancho + 4;
        campo.multiline = true;
        campo.wordWrap = true;
        campo.autoSize = TextFieldAutoSize.LEFT;
        campo.text = valor;
        if (campo.numLines > lineas) {
            var corte = campo.getLineOffset(lineas);
            var breve = StringTools.rtrim(valor.substr(0, corte));
            campo.text = breve + "…";
            while (campo.numLines > lineas && breve.length > 0) {
                breve = StringTools.rtrim(breve.substr(0, breve.length - 1));
                campo.text = breve + "…";
            }
        }
        campo.x = x - 2;
        campo.y = y - 2;
        panel.addChild(campo);
        return campo;
    }
}
