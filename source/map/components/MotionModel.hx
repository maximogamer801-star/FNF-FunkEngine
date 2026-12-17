package vs7a;

/** Modelo cinemático para adaptar al SchoolWalker; no ejecuta colisiones. */
class MotionModel {
    public var vx(default,null):Float=0; public var vz(default,null):Float=0;
    public var yaw(default,null):Float=0;
    public var animation(default,null):String='idle';
    public function new() {}
    public function update(dt:Float,x:Float,z:Float,run:Bool):Void {
        dt=Math.max(0,Math.min(0.1,dt));var len=Math.sqrt(x*x+z*z); if(len>1){x/=len;z/=len;}
        var speed=run?4.5:2.4, a=1-Math.exp(-9*dt);
        vx+=(x*speed-vx)*a;vz+=(z*speed-vz)*a;
        if(len>0.01){var goal=Math.atan2(x,z),delta=Math.atan2(Math.sin(goal-yaw),Math.cos(goal-yaw));yaw+=delta*a;}
        animation=Math.sqrt(vx*vx+vz*vz)<0.1?'idle':(run?'run':'walk');
    }
}
