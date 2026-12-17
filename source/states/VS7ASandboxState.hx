package states;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.group.FlxGroup;
import vs7a.SchoolGame;
import vs7a.SchoolGrid;

/** Banco de pruebas 2D. No sustituye Map3DState. */
class VS7ASandboxState extends FlxState {
    var game:SchoolGame;
    var tiles:FlxGroup;
    var actors:FlxGroup;
    var player:FlxSprite;
    var dots:Array<FlxSprite>=[];
    var info:FlxText;
    var message:FlxText;
    var cell:Int;
    var lastFloor:Int=-1;
    var delay:Float=0;
    var dialog:Bool=false;
    var target:vs7a.Student;
    var bagOpen:Bool=false;
    var leafs:Array<FlxSprite>=[];
    var npcCount:Int;
    public function new(npcCount:Int=3) {super(); this.npcCount=npcCount;}
    override public function create():Void {
        super.create(); FlxG.camera.bgColor=0xff172331;
        game=new SchoolGame(npcCount);
        cell=Std.int(Math.max(4,Math.min((FlxG.width-32)/SchoolGrid.WIDTH,(FlxG.height-160)/SchoolGrid.HEIGHT)));
        tiles=new FlxGroup(); add(tiles); actors=new FlxGroup();add(actors);
        player=new FlxSprite().makeGraphic(cell-2,cell-2,0xff48c8ff);actors.add(player);
        for(s in game.students){var a=new FlxSprite().makeGraphic(cell-4,cell-4,0xffffc46c);dots.push(a);actors.add(a);}
        for(i in 0...16){var l=new FlxSprite(16+FlxG.random.float(0,SchoolGrid.WIDTH*cell),90+FlxG.random.float(0,SchoolGrid.HEIGHT*cell)).makeGraphic(4,7,0xffb7d879);l.alpha=0.6;leafs.push(l);add(l);}
        info=new FlxText(12,8,FlxG.width-24,'',14);add(info);
        message=new FlxText(12,FlxG.height-66,FlxG.width-24,'Alison: prueba con 3 alumnos y aumenta a 10 o 30.',16);add(message);
        refresh();
    }
    function drawMap():Void {
        for(t in tiles.members) if(t!=null) t.destroy(); tiles.clear();
        for(z in 0...SchoolGrid.HEIGHT) for(x in 0...SchoolGrid.WIDTH) {
            var color=game.grid.walkable(x,z,game.floor)?0xff526a61:0xff263743;
            if(game.grid.doors.exists(game.grid.key(x,z,game.floor))) color=game.grid.walkable(x,z,game.floor)?0xffa78052:0xff69462d;
            if(game.grid.stairs(x,z)) color=0xff8871b4;
            if(x==11 && z==2 && game.floor==0 && !game.picked.exists('patio_01')) color=0xffb6ec79;
            tiles.add(new FlxSprite(16+x*cell,90+z*cell).makeGraphic(cell-1,cell-1,color));
        }
        lastFloor=game.floor;
    }
    function refresh():Void {
        if(lastFloor!=game.floor) drawMap();
        player.setPosition(17+game.x*cell,91+game.z*cell);
        for(i in 0...dots.length){var a=dots[i];a.visible=i<game.students.length;if(!a.visible)continue;var s=game.students[i];a.visible=s.floor==game.floor;a.setPosition(18+s.x*cell,92+s.z*cell);}
        var hour=Std.int(game.minute/60), min=Std.int(game.minute)%60;
        var near=game.nearby();
        info.text='VS 7°A | Piso '+(game.floor+1)+' | Día '+game.day+' | '+hour+':'+StringTools.lpad(Std.string(min),'0',2)+' | Monedas '+game.coins+' | Alumnos '+game.students.length+'\nWASD/flechas mover · Shift correr · E hablar/recoger · Q puerta · PgUp/PgDn escaleras violetas\nI mochila · B comprar · F5 guardar · F9 cargar · F6 efectos · Esc volver | Misión: '+game.countTalked()+'/3'+(near==null?'':' | Cerca: '+near.name);
    }
    override public function update(elapsed:Float):Void {
        super.update(elapsed);
        var k=FlxG.keys;
        if(k.justPressed.ESCAPE){if(dialog || bagOpen){dialog=false;bagOpen=false;message.text='Exploración.';}else backend.MusicBeatState.switchState(new MainMenuState());return;}
        if(dialog){
            if(k.justPressed.ONE){message.text=game.trade(target,'trade_'+target.id,'notebook','sticker')?'Intercambio realizado.':'Intercambio no disponible.';dialog=false;}
            else if(k.justPressed.TWO || k.justPressed.E){dialog=false;message.text='Conversación finalizada.';}
            refresh();return;
        }
        if(k.justPressed.I){bagOpen=!bagOpen;message.text=bagOpen?'Mochila: '+[for(e in game.bag.snapshot()) e.id+' x'+e.n].join(', '):'Exploración.';}
        if(bagOpen){refresh();return;}
        game.update(elapsed); delay-=elapsed;
        if(delay<=0){var moved=false;
            if(k.pressed.W || k.pressed.UP) moved=game.move(0,-1);
            else if(k.pressed.S || k.pressed.DOWN) moved=game.move(0,1);
            else if(k.pressed.A || k.pressed.LEFT) moved=game.move(-1,0);
            else if(k.pressed.D || k.pressed.RIGHT) moved=game.move(1,0);
            if(moved) delay=k.pressed.SHIFT?0.075:0.15;
        }
        if(k.justPressed.PAGEUP) game.changeFloor(1);
        if(k.justPressed.PAGEDOWN) game.changeFloor(-1);
        if(k.justPressed.Q){for(d in [[1,0],[-1,0],[0,1],[0,-1]]){var x=game.x+d[0],z=game.z+d[1];if(!game.occupied(x,z,game.floor) && game.grid.toggleDoor(x,z,game.floor)){drawMap();break;}}}
        if(k.justPressed.E){target=game.nearby();if(target!=null){dialog=true;message.text=target.name+': '+game.talk(target)+'\n1: ofrecer cuaderno por sticker · 2/E: despedirse';}
            else if(game.floor==0 && Math.abs(game.x-11)+Math.abs(game.z-2)<=1 && game.pickup('patio_01','pencil')) {message.text='Recogiste un lápiz.';drawMap();}
            else message.text='No hay interacción cercana.';}
        if(k.justPressed.B) message.text=game.buyNotebook()?'Compraste un cuaderno por 5 monedas.':'No tienes espacio o monedas.';
        if(k.justPressed.F5) message.text=game.save()?'Partida guardada.':'Error al guardar.';
        if(k.justPressed.F9){var loaded=SchoolGame.load();if(loaded!=null){game=loaded;while(dots.length<game.students.length){var a=new FlxSprite().makeGraphic(cell-4,cell-4,0xffffc46c);dots.push(a);actors.add(a);}lastFloor=-1;message.text='Partida cargada.';}else message.text='Sin partida válida.';}
        if(k.justPressed.F6) game.effects=!game.effects;
        for(l in leafs){l.visible=game.effects && game.floor==0;if(l.visible){l.y+=elapsed*20;l.x+=Math.sin(l.y*0.05)*elapsed*12;l.angle+=elapsed*35;if(l.y>90+SchoolGrid.HEIGHT*cell){l.y=90;l.x=16+FlxG.random.float(0,SchoolGrid.WIDTH*cell);}}}
        refresh();
    }
}
