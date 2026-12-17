package vs7a;

class Inventory {
    public var capacity(default,null):Int;
    public var items(default,null):Map<String,Int> = new Map();
    public function new(capacity:Int=20) this.capacity=capacity;
    public function count(id:String):Int return items.exists(id)?items.get(id):0;
    public function total():Int {var n=0; for(v in items) n+=v; return n;}
    public function add(id:String,n:Int):Bool {
        if(id==null || id=="" || n<=0 || n>capacity-total()) return false;
        items.set(id,count(id)+n); return true;
    }
    public function remove(id:String,n:Int):Bool {
        if(n<=0 || count(id)<n) return false;
        var left=count(id)-n; if(left==0) items.remove(id); else items.set(id,left); return true;
    }
    public function snapshot():Array<{id:String,n:Int}> {
        var result=[]; for(id in items.keys()) result.push({id:id,n:count(id)}); return result;
    }
    public function restore(data:Array<{id:String,n:Int}>):Bool {
        var tmp=new Inventory(capacity); if(data==null) return false;
        for(e in data) if(!tmp.add(e.id,e.n)) return false;
        items=tmp.items; return true;
    }
}
