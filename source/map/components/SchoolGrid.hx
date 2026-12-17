package vs7a;

/** X/Z en celdas, Y = piso * 4. Plano conceptual, no replica de un colegio real. */
class SchoolGrid {
    public static inline var WIDTH:Int = 28;
    public static inline var HEIGHT:Int = 22;
    public static inline var FLOORS:Int = 3;
    public var doors(default,null):Map<Int,Bool> = new Map();
    public function new() {
        for (f in 0...FLOORS) for (z in [4, 8, 12]) doors.set(key(8,z,f), true);
    }
    public inline function key(x:Int,z:Int,f:Int):Int return f*WIDTH*HEIGHT+z*WIDTH+x;
    public function walkable(x:Int,z:Int,f:Int):Bool {
        if (f<0 || f>=FLOORS || x<1 || z<1 || x>=WIDTH-1 || z>=HEIGHT-1) return false;
        if (f>0 && x>10 && z>9) return false;
        var k=key(x,z,f);
        if (doors.exists(k)) return doors.get(k)==true;
        if (x==8 && z>=3 && z<=13) return false;
        if (x>=2 && x<=6 && (z==5 || z==9 || z==13)) return false;
        return true;
    }
    public function toggleDoor(x:Int,z:Int,f:Int):Bool {
        var k=key(x,z,f); if (!doors.exists(k)) return false;
        doors.set(k,doors.get(k)!=true); return true;
    }
    public function stairs(x:Int,z:Int):Bool return (x==2 && z==2) || (x==24 && z==2);
    public function route(sx:Int,sz:Int,tx:Int,tz:Int,f:Int):Array<Int> {
        if (!walkable(sx,sz,f) || !walkable(tx,tz,f)) return [];
        var start=key(sx,sz,f), goal=key(tx,tz,f), q=[start], prev:Map<Int,Int>=new Map();
        prev.set(start,start); var head=0;
        while(head<q.length) {
            var a=q[head++]; if(a==goal) break;
            var x=a%WIDTH, z=Std.int(a/WIDTH)%HEIGHT;
            for (d in [[1,0],[-1,0],[0,1],[0,-1]]) {
                var nx=x+d[0], nz=z+d[1], k=key(nx,nz,f);
                if(walkable(nx,nz,f) && !prev.exists(k)) {prev.set(k,a); q.push(k);}
            }
        }
        if(!prev.exists(goal)) return [];
        var path=[]; var at=goal;
        while(at!=start) {path.push(at); at=prev.get(at);}
        path.reverse(); return path;
    }
}
