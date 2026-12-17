package vs7a;

/** Adaptador opcional. Sin proveedor de voz, los subtítulos siguen funcionando. */
class SpeechBridge {
    public var enabled:Bool=true;
    public var volume:Float=0.8;
    public var speak:Null<(text:String, locale:String, volume:Float)->Void>;
    public var cancel:Null<Void->Void>;
    public function new() {}
    public function say(text:String):Bool {
        if(!enabled || speak==null) return false;
        try {speak(text,'es-CL',Math.max(0,Math.min(1,volume)));return true;} catch(e:Dynamic) return false;
    }
    public function stop():Void {if(cancel!=null) try {cancel();} catch(e:Dynamic) {}}
}
