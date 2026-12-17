package map.components;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import openfl.display.Graphics;
import openfl.display.Sprite;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/** Una entrada de la barra rápida, en el orden de las teclas 1…9, 0. */
typedef ObjetoHud = {
    var nombre:String;
    @:optional var cantidad:Int;
}

/**
 * HUD de exploración para VS 7°A. Dibujado en Haxe a partir de la captura de Maxi.
 * Ruta: source/map/components/MapHud.hx. Se accede desde componentes.hud.
 * Los contadores reciben datos del juego. La cuenta regresiva usa tiempo de juego.
 *
 * En Map3DState, importar map.MapComponents y declarar var componentes:MapComponents.
 * En create(), justo después de add(screen):
 *     componentes = new MapComponents([{nombre: "Mochila"}, {nombre: "Bate"}]);
 *     add(componentes);
 *     componentes.hud.ponerDia(2, 2);
 *     componentes.hud.ponerCalaveras(10);
 *
 * En el mapa del colegio se puede sincronizar la luz desde el propio estado:
 *     componentes.hud.iniciarCiclo(30, 30, function(esNoche) {
 *         painter.setNight(esNoche);
 *         showFrame();
 *     });
 * Tras alternar la noche manualmente con N, llamar a componentes.hud.ponerNoche(painter.night).
 *
 * Un diálogo registra el id sólo al ocurrir el incidente:
 *     componentes.hud.registrarMolestia("dia2_recreo_cuaderno", 5);
 * Al terminar la oportunidad, pasar la elección real de esa conversación:
 *     componentes.hud.resolverMolestia("dia2_recreo_cuaderno", habloDelCuaderno);
 */
class MapHud extends FlxGroup {
    public var dia(default, null):Int = 1;
    public var multiplicador(default, null):Int = 1;
    public var segundos(default, null):Int = 30;
    public var calaveras(default, null):Int = 0;
    public var vida(default, null):Int = 100;
    public var cordura(default, null):Int = 100;
    public var noche(default, null):Bool = false;

    // Un identificador por suceso concreto. Los resueltos quedan marcados durante la partida.
    var molestias:Map<String, Int> = new Map();
    static inline var RESUELTA:Int = -1;
    var restante:Float = 30;
    var duracionDia:Int = 30;
    var duracionNoche:Int = 30;
    var alLlegarACero:Null<Void->Void>;
    var alCambiarFase:Null<Bool->Void>;
    var objetos:Array<ObjetoHud> = [];
    var seleccion:Int = -1;
    var textoMapa:String = "Abrir mapa (M)";
    var accion:String = "Marcar";
    var teclaAccion:String = "Z";
    var carrera:String = "Correr";
    var teclaCarrera:String = "SHIFT";

    var sistema:PlacaHud;
    var dias:PlacaHud;
    var clima:PlacaHud;
    var reloj:PlacaHud;
    var mapa:PlacaHud;
    var estado:PlacaHud;
    var barra:PlacaHud;
    var atajos:PlacaHud;
    var anchoVista:Int = 0;
    var altoVista:Int = 0;

    public function new(?inventario:Array<ObjetoHud>) {
        super();
        sistema = placa(198, 43);
        dias = placa(232, 38);
        clima = placa(138, 96);
        reloj = placa(138, 31);
        mapa = placa(138, 100);
        estado = placa(254, 93);
        barra = placa(404, 42);
        atajos = placa(148, 62);

        dibujarSistema();
        dibujarDia();
        dibujarClima();
        dibujarReloj();
        dibujarMapa();
        dibujarEstado();
        dibujarAtajos();
        ponerObjetos(inventario == null ? [] : inventario);
        ubicar();
    }

    function placa(ancho:Int, alto:Int):PlacaHud {
        var p = new PlacaHud(ancho, alto);
        add(p);
        return p;
    }

    public function ponerDia(numero:Int, factor:Int = 1):Void {
        numero = numero < 1 ? 1 : numero;
        factor = factor < 1 ? 1 : factor;
        if (dia == numero && multiplicador == factor) return;
        dia = numero;
        multiplicador = factor;
        dibujarDia();
    }

    public function ponerNoche(valor:Bool):Void {
        if (noche == valor) return;
        noche = valor;
        dibujarClima();
        if (duracionDia > 0) {
            restante = noche ? duracionNoche : duracionDia;
            actualizarSegundo();
        }
    }

    /**
     * Ciclo del mapa. Avanza los días según el multiplicador al amanecer.
     * Las fases son configurables y duran 30 s cada una al crear el HUD.
     * El aviso recibe true al anochecer o false al amanecer.
     */
    public function iniciarCiclo(segundosDeDia:Int, segundosDeNoche:Int, ?alCambiar:Bool->Void):Void {
        duracionDia = segundosDeDia < 1 ? 1 : segundosDeDia;
        duracionNoche = segundosDeNoche < 1 ? 1 : segundosDeNoche;
        restante = noche ? duracionNoche : duracionDia;
        alCambiarFase = alCambiar;
        alLlegarACero = null;
        actualizarSegundo();
    }

    /** Cuenta independiente del ciclo. Al terminar muestra 00:00 y avisa una vez. */
    public function iniciarCuenta(duracion:Int, ?alTerminar:Void->Void):Void {
        duracionDia = 0;
        alCambiarFase = null;
        restante = duracion < 0 ? 0 : duracion;
        alLlegarACero = restante > 0 ? alTerminar : null;
        actualizarSegundo();
    }

    public function ponerCalaveras(total:Int):Void {
        total = total < 0 ? 0 : total;
        if (total == calaveras) return;
        calaveras = total;
        dibujarEstado();
    }

    public function ponerVida(porcentaje:Int):Void {
        var valor = limitarPorcentaje(porcentaje);
        if (valor == vida) return;
        vida = valor;
        dibujarEstado();
    }

    /**
     * Llamar cuando sucede algo que le molesta al personaje. Registrar el hecho
     * conserva la cordura. El diálogo usará el mismo id al decidir qué ocurrió.
     */
    public function registrarMolestia(id:String, perdida:Int = 5):Bool {
        if (id == null || StringTools.trim(id).length == 0 || molestias.exists(id)) return false;
        molestias.set(id, limitarPorcentaje(perdida));
        return true;
    }

    /**
     * Llamar al hablar del suceso (true) o al cerrar esa oportunidad en silencio (false).
     * Hablar de otro tema deja el suceso pendiente. Repetir un cierre no duplica el gasto.
     */
    public function resolverMolestia(id:String, loHablo:Bool):Bool {
        if (id == null) return false;
        var perdida = molestias.get(id);
        if (perdida == null || perdida == RESUELTA) return false;
        molestias.set(id, RESUELTA);
        if (!loHablo && perdida > 0 && cordura > 0) {
            cordura = limitarPorcentaje(cordura - perdida);
            dibujarEstado();
        }
        return true;
    }

    static inline function limitarPorcentaje(valor:Int):Int {
        return valor < 0 ? 0 : (valor > 100 ? 100 : valor);
    }

    /** Hasta diez ranuras. El índice seleccionado empieza en 0; -1 equivale a ninguna. */
    public function ponerObjetos(lista:Array<ObjetoHud>, indice:Int = -1):Void {
        objetos = [];
        if (lista != null) {
            for (o in lista) {
                if (objetos.length == 10) break;
                if (o == null || o.nombre == null || StringTools.trim(o.nombre) == "") continue;
                var cantidad = o.cantidad;
                objetos.push({nombre: o.nombre, cantidad: cantidad == null ? 1 : cantidad});
            }
        }
        seleccion = indice >= 0 && indice < objetos.length ? indice : -1;
        dibujarBarra();
    }

    public function seleccionarRanura(indice:Int):Void {
        var nueva = indice >= 0 && indice < objetos.length ? indice : -1;
        if (nueva == seleccion) return;
        seleccion = nueva;
        dibujarBarra();
    }

    /** Leyendas de los controles que maneja el estado. Una leyenda vacía oculta ese aviso. */
    public function ponerAtajos(leyendaMapa:String, accion1:String, tecla1:String,
            accion2:String = "Correr", tecla2:String = "SHIFT"):Void {
        textoMapa = leyendaMapa;
        accion = accion1;
        teclaAccion = tecla1;
        carrera = accion2;
        teclaCarrera = tecla2;
        dibujarMapa();
        dibujarAtajos();
    }

    /** Los botones de plataforma de la esquina superior izquierda son opcionales. */
    public function mostrarBarraSistema(mostrar:Bool):Void {
        sistema.visible = mostrar;
    }

    override public function update(elapsed:Float):Void {
        super.update(elapsed);
        if (anchoVista != FlxG.width || altoVista != FlxG.height) ubicar();
        if (restante <= 0 || elapsed <= 0) return;
        if (duracionDia > 0 && elapsed >= restante) {
            avanzarFase(elapsed - restante);
            return;
        }
        restante = Math.max(0, restante - elapsed);
        actualizarSegundo();
        if (restante == 0 && alLlegarACero != null) {
            var aviso = alLlegarACero;
            alLlegarACero = null;
            aviso();
        }
    }

    // Conserva la fracción sobrante incluso si un fotograma abarca varias fases.
    function avanzarFase(sobrante:Float):Void {
        var esNoche = !noche;
        var periodo:Float = (duracionDia : Float) + duracionNoche;
        var amaneceres = Math.floor(sobrante / periodo) + (esNoche ? 0 : 1);
        sobrante %= periodo;
        var primera = esNoche ? duracionNoche : duracionDia;
        if (sobrante >= primera) {
            sobrante -= primera;
            esNoche = !esNoche;
            if (!esNoche) amaneceres++;
        }
        if (amaneceres > 0) {
            var nuevoDia = dia + amaneceres * (multiplicador : Float);
            ponerDia(Std.int(Math.min(nuevoDia, 2147483647.0)), multiplicador);
        }
        var cambio = esNoche != noche;
        if (cambio) {
            noche = esNoche;
            dibujarClima();
        }
        restante = (esNoche ? duracionNoche : duracionDia) - sobrante;
        actualizarSegundo();
        if (cambio && alCambiarFase != null) alCambiarFase(noche);
    }

    function actualizarSegundo():Void {
        var actual = Math.ceil(restante);
        if (actual == segundos) return;
        segundos = actual;
        dibujarReloj();
    }

    function ubicar():Void {
        anchoVista = FlxG.width;
        altoVista = FlxG.height;
        var u = Math.min(anchoVista / 1192.0, altoVista / 670.0);
        var centro = anchoVista * 0.5;
        var derecha = anchoVista - 138 * u;
        sistema.colocar(0, 0, u);
        dias.colocar(centro - 116 * u, 0, u);
        clima.colocar(derecha, 0, u);
        reloj.colocar(derecha, 96 * u, u);
        mapa.colocar(derecha, 126 * u, u);
        estado.colocar(5 * u, altoVista * 0.822 - 93 * u, u);
        barra.colocar(centro - 202 * u, altoVista - 42 * u, u);
        atajos.colocar(anchoVista - 148 * u, altoVista - 62 * u, u);
    }

    function dibujarDia():Void {
        dias.empezar();
        dias.manuscrito("Día: " + dia, 116, 19, 13.7, 0xFFFFFF);
        dias.manuscrito("x" + multiplicador, 189, 18, 13.2, 0xE3ED55);
        dias.terminar();
    }

    function dibujarReloj():Void {
        var min = StringTools.lpad(Std.string(Std.int(segundos / 60)), "0", 2);
        var seg = StringTools.lpad(Std.string(segundos % 60), "0", 2);
        reloj.empezar();
        reloj.manuscrito(min + ":" + seg, 69, 15.4, 16.3, 0xFFFFF4);
        reloj.terminar();
    }

    function dibujarClima():Void {
        clima.empezar();
        if (noche) {
            // Creciente dibujada sobre transparencia para que se vea el mapa por el hueco.
            var g = clima.tinta;
            g.beginFill(0xFFE9A8);
            g.moveTo(69, 15);
            g.curveTo(32, 18, 41, 49);
            g.curveTo(53, 72, 77, 54);
            g.curveTo(49, 55, 54, 32);
            g.curveTo(56, 21, 69, 15);
            g.endFill();
            clima.circulo(85, 19, 2, 0xFFFAE0);
            clima.circulo(94, 32, 1.8, 0xFFFAE0);
        } else {
            for (i in 0...8) {
                var ang = i * Math.PI / 4;
                var cx = Math.cos(ang);
                var cy = Math.sin(ang);
                clima.linea([57 + 24 * cx, 39 + 24 * cy, 57 + 29 * cx, 39 + 29 * cy], 0xFFE69A, 3.5);
            }
            clima.circulo(57, 39, 18, 0xFFCD55);
        }
        var nube = noche ? 0xD6DEEB : 0xFFFFF6;
        clima.rect(42, 63, 69, 24, nube, 1, 23);
        clima.circulo(56, 67, 14, nube);
        clima.circulo(74, 61, 20, nube);
        clima.circulo(94, 68, 16, nube);
        clima.terminar();
    }

    function dibujarMapa():Void {
        mapa.visible = textoMapa != null && textoMapa.length > 0;
        mapa.empezar();
        if (mapa.visible) {
            var borde = 0xE7F7AD;
            mapa.poligono([48,21,65,15,65,55,48,62], 0x83C16B);
            mapa.poligono([65,15,85,22,85,62,65,55], 0x5A9B55);
            mapa.poligono([85,22,103,16,103,56,85,62], 0x92C880);
            mapa.linea([48,62,48,21,65,15,85,22,103,16,103,56,85,62,65,55,48,62], borde, 2.7);
            mapa.linea([65,15,67,35,60,42,65,55], borde, 1.8);
            mapa.linea([48,38,63,42,75,36,94,43,103,37], borde, 2);
            mapa.linea([85,62,83,53,94,43,90,27], borde, 2);
            var g = mapa.tinta;
            g.beginFill(0xD65A3C);
            g.moveTo(86, 37);
            g.curveTo(74, 24, 76, 16);
            g.curveTo(76, 6, 86, 6);
            g.curveTo(98, 6, 97, 17);
            g.curveTo(97, 24, 86, 37);
            g.endFill();
            mapa.circulo(86.5, 16.5, 4, 0xFFD583);
            if (textoMapa == "Abrir mapa (M)")
                mapa.manuscrito(textoMapa, 75, 85, 11.9, 0xFFFFF4);
            else
                mapa.texto(textoMapa, 0, 70, 138, 30, 15, 0xFFFFF4, true);
        }
        mapa.terminar();
    }

    function dibujarEstado():Void {
        estado.empezar();
        var hueso = 0xFAF9F2;
        estado.circulo(19, 15, 10, 0x1D1519, 0.86);
        estado.circulo(19, 14, 9, hueso);
        estado.rect(13, 16, 12, 9, hueso, 1, 4);
        estado.circulo(15.6, 15, 2.3, 0x362D33);
        estado.circulo(22.8, 15, 2.3, 0x362D33);
        estado.poligono([19,17,17.6,20,20.5,20], 0x362D33);
        estado.linea([17,22,17,25], 0x736761, 1);
        estado.linea([21,22,21,25], 0x736761, 1);
        estado.manuscrito(Std.string(calaveras), 36, 16, 14.5, 0xFFFFFF, false);

        medidor(34, vida, 0x54F43C, 0x91FC62);
        medidor(67, cordura, 0xFA9937, 0xFFB152);
        // Cruz de vida.
        estado.rect(15, 40, 4, 13, 0xEDFFCA);
        estado.rect(11, 44, 12, 4, 0xEDFFCA);
        // Cerebro en el mismo sitio que ocupaban los cubiertos del hambre.
        var g = estado.tinta;
        g.lineStyle(1.2, 0xAC5724);
        g.beginFill(0xFFF0BC);
        g.moveTo(17, 71);
        g.curveTo(13, 68, 11, 73);
        g.curveTo(6, 74, 9, 79);
        g.curveTo(7, 83, 12, 84);
        g.curveTo(15, 88, 17, 85);
        g.curveTo(21, 88, 24, 83);
        g.curveTo(28, 80, 24, 76);
        g.curveTo(24, 72, 21, 72);
        g.curveTo(20, 69, 17, 71);
        g.endFill();
        estado.linea([17,72,16,76,17,80,16,84], 0xBA742F, 1.3);
        estado.linea([10,78,13,77,13,75], 0xBA742F, 1.2);
        estado.linea([23,79,20,78,19,81], 0xBA742F, 1.2);
        estado.terminar();
    }

    function medidor(y:Int, valor:Int, color:Int, brillo:Int):Void {
        estado.rect(3, y + 1, 245, 25, 0x18130E, 0.63, 3);
        estado.rect(3, y, 245, 24, 0x322E26, 0.96, 3);
        estado.rect(6, y + 3, 239, 18, 0x494B45, 0.95);
        var lleno = Math.round(239 * valor / 100);
        if (lleno > 0) {
            estado.rect(6, y + 3, lleno, 18, color);
            estado.rect(6, y + 3, lleno, 2, brillo, 0.82);
        }
    }

    function dibujarBarra():Void {
        barra.visible = objetos.length > 0;
        barra.empezar();
        var inicio = (404 - (objetos.length * 40 - 3)) / 2;
        for (i in 0...objetos.length) {
            var x = Math.floor(inicio + i * 40);
            var elegido = i == seleccion;
            if (elegido) barra.rect(x - 2, 0, 41, 41, 0xEBF3F7, 1, 5);
            barra.rect(x, 2, 37, 37, 0x1B181A, elegido ? 0.96 : 0.8, 4);
            var obj = objetos[i];
            var apilado = obj.cantidad != null && obj.cantidad > 1;
            barra.texto(Std.string((i + 1) % 10), x + 1, 1, 18, 12, 9, 0xFFFFFF, false, TextFormatAlign.LEFT);
            barra.texto(obj.nombre, x, 9, 37, apilado ? 20 : 25, 10, 0xFFFFFF, false, TextFormatAlign.CENTER, true);
            if (apilado) {
                barra.texto("x" + obj.cantidad, x, 27, 37, 12, 10, 0xFFFFFF, false, TextFormatAlign.RIGHT);
            }
        }
        barra.terminar();
    }

    function dibujarAtajos():Void {
        atajos.empezar();
        filaAtajo(4, accion, teclaAccion);
        filaAtajo(33, carrera, teclaCarrera);
        atajos.terminar();
    }

    function filaAtajo(y:Int, titulo:String, tecla:String):Void {
        if (titulo == null || titulo.length == 0) return;
        atajos.rect(3, y, 140, 26, 0x1A1717, 0.76, 3);
        atajos.texto(titulo, 8, y, 99, 26, 14, 0xFFFFFF, false, TextFormatAlign.LEFT);
        if (tecla == null || tecla == "") return;
        var w = tecla.length > 2 ? 26 : 20;
        var x = 140 - w;
        atajos.rect(x, y + 4, w, 17, 0xFBFAF3, 1, 3);
        atajos.texto(tecla, x, y + 3, w, 19, tecla.length > 2 ? 8 : 12, 0x282525, false, TextFormatAlign.CENTER, false, false);
    }

    function dibujarSistema():Void {
        sistema.empezar();
        var negro = 0x0E0E12;
        var blanco = 0xF4F5F6;
        sistema.circulo(24, 21, 14, negro, 0.94);
        sistema.poligono([18,14,32,18,28,31,14,27], blanco);
        sistema.poligono([22,20,26,21,25,25,21,24], negro);
        sistema.rect(42, 7, 87, 28, negro, 0.94, 27);
        for (i in 0...3) sistema.rect(53, 16 + i * 4, 13, 1.7, blanco);
        sistema.rect(79, 15, 14, 10, blanco, 1, 3);
        sistema.poligono([82,23,82,28,87,24], blanco);
        for (i in 0...3) sistema.circulo(82.5 + i * 3, 20, 0.7, negro);
        sistema.rect(110, 13, 5, 12, blanco, 1, 5);
        sistema.linea([108,19,108,23,111,26,114,26,117,23,117,19], 0xD5D7D8, 1.3);
        sistema.linea([112.5,26,112.5,29], blanco, 1.5);
        sistema.circulo(148, 21, 14, negro, 0.94);
        sistema.circulo(148, 18, 3, 0x838992);
        sistema.linea([142,26,145,22,151,22,154,26], 0x838992, 1.4);
        sistema.circulo(182, 21, 14, negro, 0.94);
        sistema.circulo(182, 21, 4, 0x9BA2AB);
        sistema.circulo(182, 21, 2, negro);
        sistema.terminar();
    }
}

/** Cada placa conserva su propia textura. Un cambio del reloj repinta sólo sus dígitos. */
private class PlacaHud extends FlxSprite {
    var lienzo:Sprite;
    public var tinta(get, never):Graphics;
    inline function get_tinta():Graphics return lienzo.graphics;

    public function new(w:Int, h:Int) {
        super();
        makeGraphic(w, h, 0x00000000, true);
        scrollFactor.set(0, 0);
        antialiasing = true;
        active = false;
        lienzo = new Sprite();
    }

    public function colocar(px:Float, py:Float, unidad:Float):Void {
        scale.set(unidad, unidad);
        updateHitbox();
        x = Math.round(px);
        y = Math.round(py);
    }

    public function empezar():Void {
        lienzo.graphics.clear();
        lienzo.removeChildren();
    }

    public function terminar():Void {
        pixels.lock();
        pixels.fillRect(pixels.rect, 0x00000000);
        pixels.draw(lienzo);
        pixels.unlock();
        dirty = true;
    }

    public function rect(x:Float, y:Float, w:Float, h:Float, color:Int,
            alpha:Float = 1, radio:Float = 0):Void {
        tinta.lineStyle();
        tinta.beginFill(color, alpha);
        if (radio > 0) tinta.drawRoundRect(x, y, w, h, radio, radio);
        else tinta.drawRect(x, y, w, h);
        tinta.endFill();
    }

    public function circulo(x:Float, y:Float, r:Float, color:Int, alpha:Float = 1):Void {
        tinta.lineStyle();
        tinta.beginFill(color, alpha);
        tinta.drawCircle(x, y, r);
        tinta.endFill();
    }

    public function poligono(p:Array<Float>, color:Int):Void {
        tinta.lineStyle();
        tinta.beginFill(color);
        recorrer(p);
        tinta.lineTo(p[0], p[1]);
        tinta.endFill();
    }

    public function linea(p:Array<Float>, color:Int, ancho:Float):Void {
        tinta.lineStyle(ancho, color);
        recorrer(p);
        tinta.lineStyle();
    }

    function recorrer(p:Array<Float>):Void {
        tinta.moveTo(p[0], p[1]);
        var i = 2;
        while (i < p.length) {
            tinta.lineTo(p[i], p[i + 1]);
            i += 2;
        }
    }

    // Letras y cifras trazadas a mano. El contador conserva su forma en Windows y HTML5.
    public function manuscrito(cadena:String, x:Float, cy:Float, alto:Float, color:Int, centrar:Bool = true):Void {
        var escala = alto / 10;
        var ancho = 0.0;
        for (i in 0...cadena.length) ancho += avance(cadena.charAt(i));
        var inicio = centrar ? x - (ancho - 1) * escala / 2 : x;
        for (capa in 0...2) {
            var cursor = inicio;
            var g = tinta;
            g.lineStyle((capa == 0 ? 3.0 : 1.65) * escala,
                capa == 0 ? 0x282126 : color, capa == 0 ? 0.78 : 1);
            for (i in 0...cadena.length) {
                var letra = cadena.charAt(i);
                glifo(g, letra, cursor, cy - alto * 0.5 + (capa == 0 ? 0.65 : 0), escala);
                cursor += avance(letra) * escala;
            }
            g.lineStyle();
        }
    }

    static function avance(letra:String):Float {
        return switch (letra) {
            case "i", "í", ":", "(", ")": 3.8;
            case " ": 3.4;
            case "1", "r": 5.5;
            case "M", "m": 9.6;
            default: 7.6;
        }
    }

    // Cada contorno se expresa en una cuadrícula de diez unidades de alto.
    static function glifo(g:Graphics, letra:String, izquierda:Float, arriba:Float, e:Float):Void {
        inline function px(x:Float, y:Float):Float return izquierda + (x + (9 - y) * 0.16) * e;
        inline function py(y:Float):Float return arriba + y * e;
        inline function mover(x:Float, y:Float):Void g.moveTo(px(x, y), py(y));
        inline function linea(x:Float, y:Float):Void g.lineTo(px(x, y), py(y));
        inline function curva(a:Float, b:Float, x:Float, y:Float):Void g.curveTo(px(a, b), py(b), px(x, y), py(y));
        switch (letra) {
            case "0":
                mover(4, 0.8); curva(0.6, 0, 0.9, 6.6); curva(1, 11, 4.3, 9);
                curva(6.8, 7, 6, 2.6); curva(5.6, 0.5, 4, 0.8);
            case "1": mover(0.6, 3); linea(3, 0.9); linea(2.6, 9.3);
            case "2":
                mover(0.8, 2.4); curva(3.5, -0.8, 5.5, 1.8); curva(7, 4.3, 1.1, 9);
                curva(3.4, 8.7, 6.1, 9.1);
            case "3":
                mover(0.7, 1.7); curva(3.7, 0.4, 5.7, 1.4); curva(5.9, 3.5, 2.8, 4.8);
                curva(7, 4.2, 5.3, 7.7); curva(3.7, 10.6, 0.6, 8.5);
            case "4": mover(4.5, 0.6); linea(0.6, 6.4); linea(6.3, 6.4); mover(4.8, 3.4); linea(4.2, 9.3);
            case "5":
                mover(5.8, 1.1); linea(1.4, 1.3); linea(1.2, 5);
                curva(6.1, 3.3, 5.6, 7); curva(4.9, 10.7, 0.6, 8.7);
            case "6":
                mover(5.3, 0.8); curva(0.4, 2, 0.8, 7.5); curva(1.6, 11.3, 5, 8.3);
                curva(7.7, 4.5, 3.7, 4.7); curva(2.1, 4.8, 1.3, 6.7);
            case "7": mover(0.4, 1.1); linea(6.1, 1); curva(3.6, 4.8, 2.1, 9.4);
            case "8":
                mover(3.2, 4.8); curva(-1.1, 2.5, 2.6, 0.7); curva(7.8, 0.2, 5.2, 3.7);
                linea(2, 5.8); curva(-1.7, 9.6, 2.9, 9.4); curva(9.2, 8.6, 3.2, 4.8);
            case "9":
                mover(5.5, 3.4); curva(5.7, 0.1, 3, 1); curva(-0.3, 2.1, 1.1, 5.2);
                curva(2.8, 7.1, 5.2, 4); curva(5.4, 7, 2.4, 9.3);
            case "D":
                mover(0.9, 9.2); linea(1.1, 0.8); curva(5.8, 0.5, 6.6, 4.3);
                curva(7, 8.1, 0.9, 9.2);
            case "A": mover(0.2, 9); linea(3.3, 1); linea(6.1, 9.4); mover(1.4, 6.1); linea(5.2, 6.1);
            case "M": mover(0.5, 9.2); linea(1, 1.1); linea(4.6, 6.1); linea(7.9, 0.9); linea(8.2, 9.1);
            case "i", "í":
                mover(1, 4.3); linea(1, 9);
                if (letra == "í") { mover(0.6, 2.3); linea(2.3, 0.7); }
                else { mover(1.2, 1.9); linea(1.3, 2); }
            case "a":
                mover(5.4, 4.4); curva(3.1, 2.3, 1.3, 5.5); curva(-0.7, 10, 2.7, 8.9);
                curva(4.5, 8, 5.3, 4.8); linea(5.4, 9.2);
            case "b":
                mover(1, 0.8); linea(1, 9); curva(2.2, 2.2, 5.4, 4.5);
                curva(7.4, 7.1, 3.7, 9); curva(2.2, 9.7, 1.2, 8.7);
            case "r": mover(0.8, 9); linea(1, 4.2); linea(1.2, 6); curva(3, 2.8, 4.3, 4.1);
            case "m":
                mover(0.8, 9); linea(1, 4.1); linea(1.1, 6.4); curva(4.7, 1.3, 4.4, 6.4);
                linea(4.4, 8.8); curva(5.4, 3.1, 7, 4.1); curva(8.2, 4.3, 8, 9);
            case "p":
                mover(0.8, 11.6); linea(1.3, 4); linea(1.6, 5.8); curva(4, 2.3, 5.4, 4.5);
                curva(7.3, 7.6, 3.1, 8.4); linea(1.4, 8.1);
            case "x": mover(0.8, 4); linea(5.8, 9.1); mover(5.7, 3.8); linea(0.7, 9.1);
            case ":": mover(1.3, 4.2); linea(1.3, 4.5); mover(1.2, 8.3); linea(1.2, 8.6);
            case "(": mover(2.8, 0.8); curva(-0.8, 5, 2.5, 10.4);
            case ")": mover(0.3, 0.8); curva(3.5, 5.1, 0.4, 10.4);
            default:
        }
    }

    public function texto(valor:String, x:Float, y:Float, w:Float, h:Float, tam:Int,
            color:Int, cursiva:Bool = false, alineacion:TextFormatAlign = CENTER,
            envolver:Bool = false, contorno:Bool = true):Void {
        var campo = new TextField();
        campo.selectable = false;
        campo.mouseEnabled = false;
        var variasPalabras = envolver && valor.indexOf(" ") >= 0;
        campo.multiline = variasPalabras;
        campo.wordWrap = variasPalabras;
        campo.width = w;
        campo.height = h + 5;
        var fuente = #if (windows || html5) "Arial" #else "_sans" #end;
        var formato = new TextFormat(fuente, tam, color, true, cursiva);
        formato.align = alineacion;
        campo.defaultTextFormat = formato;
        campo.text = valor;
        while (tam > 6 && (campo.textWidth > w - 4 || campo.textHeight > h)) {
            formato.size = --tam;
            campo.setTextFormat(formato);
        }
        campo.x = x;
        campo.y = Math.round(y + (h - campo.textHeight) * 0.5 - 2);
        if (contorno) campo.filters = [new GlowFilter(0x221B1C, 0.94, 2, 2, 2)];
        lienzo.addChild(campo);
    }
}
