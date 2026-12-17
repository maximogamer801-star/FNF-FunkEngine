package vs7a;

class Student {
    public var id(default,null):String;
    public var name:String;
    public var personality:String;
    public var x:Int; public var z:Int; public var floor:Int;
    public var inventory:Inventory=new Inventory(12);
    public var route:Array<Int>=[];
    public function new(id:String,name:String,personality:String,x:Int,z:Int,floor:Int) {
        this.id=id; this.name=name; this.personality=personality; this.x=x; this.z=z; this.floor=floor;
        inventory.add('sticker',1);
    }
    public static function create(count:Int=30):Array<Student> {
        var result=[]; var traits=['curioso','amable','creativo','tranquilo','entusiasta','organizado'];
        for(i in 0...Std.int(Math.min(30,Math.max(0,count)))) {
            var id='ALU_'+StringTools.lpad(Std.string(i+1),'0',2);
            result.push(new Student(id,'Alumno '+(i+1),traits[i%traits.length],10+i%10,3+Std.int(i/10)*2,0));
        }
        return result;
    }
}
