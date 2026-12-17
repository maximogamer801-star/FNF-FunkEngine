package map;

import flixel.group.FlxGroup;
import map.components.MapHud;
import map.components.MapHud.ObjetoHud;
import map.components.MapNotifications;

/** El estado añade este grupo una vez, después de dibujar el mapa. */
class MapComponents extends FlxGroup {
    public final hud:MapHud;
    public final avisos:MapNotifications;

    public function new(?inventario:Array<ObjetoHud>) {
        super();
        hud = new MapHud(inventario);
        avisos = new MapNotifications();

        add(hud);
        add(avisos); // Las notificaciones se dibujan por encima del HUD.
    }
}
