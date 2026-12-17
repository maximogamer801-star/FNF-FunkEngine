package vs7a;

import haxe.Json;
import flixel.util.FlxSave;

/** Modelo de juego sin dependencia del renderizador 3D. */
class SchoolGame {
    public var grid(default,null)=new SchoolGrid();
    public var students(default,null):Array<Student>;
    public var bag(default,null)=new Inventory(30);
    public var x:Int=10; public var z:Int=2; public var floor:Int=0;
    public var coins(default,null):Int=20;
    public var minute(default,null):Float=480;
    public var day(default,null):Int=1;
    public var talked(default,null):Map<String,Bool>=new Map();
    public var trades(default,null):Map<String,Bool>=new Map();
    public var picked(default,null):Map<String,Bool>=new Map();
    public var role:String='Explorador';
    public var effects:Bool=true;
    public var questDone(default,null):Bool=false;
    var timer:Float=0;
    public function new(count:Int=30) {students=Student.create(count); bag.add('notebook',2);}
    public function occupied(x:Int,z:Int,f:Int,?ignore:Student):Bool {
        for(s in students) if(s!=ignore && s.x==x && s.z==z && s.floor==f) return true;
        return false;
    }
    public function move(dx:Int,dz:Int):Bool {
        if(Math.abs(dx)+Math.abs(dz)!=1) return false;
        var nx=x+dx,nz=z+dz;
        if(!grid.walkable(nx,nz,floor) || occupied(nx,nz,floor)) return false;
        x=nx; z=nz; return true;
    }
    public function changeFloor(delta:Int):Bool {
        var f=floor+delta;
        if(Math.abs(delta)!=1 || !grid.stairs(x,z) || !grid.walkable(x,z,f) || occupied(x,z,f)) return false;
        floor=f; return true;
    }
    public function nearby():Null<Student> {
        for(s in students) if(s.floor==floor && Math.abs(s.x-x)+Math.abs(s.z-z)<=1) return s;
        return null;
    }
    public function talk(s:Student):String {
        if(s==null || s.floor!=floor || Math.abs(s.x-x)+Math.abs(s.z-z)>1) return 'Acércate a un alumno.';
        talked.set(s.id,true);
        if(!questDone && countTalked()>=3) {questDone=true; coins+=15;}
        return '¡Hola! Soy '+s.name+'. Hoy me siento '+s.personality+'.';
    }
    public function countTalked():Int {var n=0; for(v in talked) if(v) n++; return n;}
    public function trade(s:Student,id:String,give:String,receive:String):Bool {
        if(s==null || s.floor!=floor || Math.abs(s.x-x)+Math.abs(s.z-z)>1 || id==null || id=='' || trades.exists(id) || give==receive) return false;
        if(bag.count(give)<1 || s.inventory.count(receive)<1) return false;
        // Ambos inventarios conservan su tamaño; no hay escrituras parciales por capacidad.
        bag.remove(give,1); s.inventory.remove(receive,1);
        bag.add(receive,1); s.inventory.add(give,1); trades.set(id,true); return true;
    }
    public function pickup(id:String,item:String):Bool {
        if(id==null || id=='' || picked.exists(id) || !bag.add(item,1)) return false;
        picked.set(id,true); return true;
    }
    public function buyNotebook():Bool {if(coins<5 || !bag.add('notebook',1)) return false; coins-=5; return true;}
    public function update(dt:Float):Void {
        dt=Math.max(0,Math.min(dt,0.25)); minute+=dt*2;
        if(minute>=1440){minute-=1440;day++;}
        timer+=dt; if(timer<0.5) return; timer=0;
        for(i in 0...students.length) {
            var s=students[i]; if((s.floor==floor && Math.abs(s.x-x)+Math.abs(s.z-z)<=1) || s.floor!=floor) continue;
            if(s.route.length==0) {
                var tx=10+(i+Std.int(minute/30))%10, tz=3+i%6;
                s.route=grid.route(s.x,s.z,tx,tz,s.floor);
            }
            if(s.route.length==0) continue;
            var k=s.route[0], nx=k%SchoolGrid.WIDTH, nz=Std.int(k/SchoolGrid.WIDTH)%SchoolGrid.HEIGHT;
            if(grid.walkable(nx,nz,s.floor) && !occupied(nx,nz,s.floor,s) && !(nx==x && nz==z && s.floor==floor)) {s.x=nx;s.z=nz;s.route.shift();} else s.route=[];
        }
    }
    static function keys(m:Map<String,Bool>):Array<String> {var a=[];for(k in m.keys()) if(m.get(k)) a.push(k);return a;}
    static function flags(a:Array<String>):Map<String,Bool> {var m:Map<String,Bool>=new Map();for(k in a) m.set(k,true);return m;}
    public function serialize():String return Json.stringify({version:1,x:x,z:z,floor:floor,coins:coins,minute:minute,day:day,role:role,effects:effects,questDone:questDone,bag:bag.snapshot(),talked:keys(talked),trades:keys(trades),picked:keys(picked),students:[for(s in students) {id:s.id,x:s.x,z:s.z,floor:s.floor,bag:s.inventory.snapshot()}]});
    public static function parse(raw:String):Null<SchoolGame> {
        try {
            var d:Dynamic=Json.parse(raw); if(d.version!=1) return null;
            var records:Array<Dynamic>=d.students; if(records==null || records.length>30) return null;
            var g=new SchoolGame(records.length); if(!g.bag.restore(d.bag)) return null;
            if(!g.grid.walkable(d.x,d.z,d.floor) || d.coins<0 || d.day<1 || d.minute<0 || d.minute>=1440) return null;
            g.x=d.x;g.z=d.z;g.floor=d.floor;g.coins=d.coins;g.day=d.day;g.minute=d.minute;g.role=d.role;g.effects=d.effects;g.questDone=d.questDone;
            g.talked=flags(d.talked);g.trades=flags(d.trades);g.picked=flags(d.picked);
            for(i in 0...records.length) {var r=records[i],s=g.students[i]; if(r.id!=s.id || !g.grid.walkable(r.x,r.z,r.floor) || !s.inventory.restore(r.bag)) return null; s.x=r.x;s.z=r.z;s.floor=r.floor;}
            return g;
        } catch(e:Dynamic) {return null;}
    }
    public function save():Bool {try {var s=new FlxSave(); if(!s.bind('vs7a_school_v1')) return false; s.data.json=serialize(); return s.flush();} catch(e:Dynamic) return false;}
    public static function load():Null<SchoolGame> {try {var s=new FlxSave();if(!s.bind('vs7a_school_v1') || s.data.json==null) return null;return parse(s.data.json);} catch(e:Dynamic) return null;}
}
