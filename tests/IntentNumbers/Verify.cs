using Godot;
using GeminiSilent.Patches;
class Verify
{
    static int checks;
    static void Check(bool ok, string test)
    {
        if (!ok) throw new Exception(test);
        checks++;
    }

    static Rect2 Scaled(Rect2 rect, float factor) => new(rect.Position * factor, rect.Size * factor);

    static void Main()
    {
        // Approximate screen bounds from R22 client screenshot. Geometry data
        // validates the pure placement policy, not actual game callbacks.
        var frame = new Rect2(0,0,1280,720);
        var glyph = new Rect2(925,248,72,116);
        var intent = new Rect2(938,261,56,41);
        var s = 2f/3f;
        float Offset(Rect2 g, Rect2 i, float scale, bool right = true)
            => RicochetNumber.Offset(g, i, frame, scale, right);
        float dx = Offset(glyph, intent, s);
        Check(dx > 0 && dx <= 240, "positive shift");
        Check(Offset(glyph,intent,s,false) < 0,"alternate shift");
        Check(Offset(new Rect2(700,248,72,116), intent,s)==0,"horizontal clearance");
        Check(Offset(new Rect2(925,330,72,116),intent,s)==0,"vertical clearance");
        Check(Offset(new Rect2(925,302,72,116),intent,s)==0,"touching only");
        Check(Offset(default,intent,s)==0 && Offset(glyph,default,s)==0,"unknown dimensions");
        Check(Offset(glyph,intent,0)==0 && Offset(glyph,intent,-1)==0,"bad scaling");
        Check(Offset(glyph,intent,float.NaN)==0 && Offset(glyph,intent,float.PositiveInfinity)==0,"non-finite scaling");
        Check(Offset(new Rect2(930,250,float.NaN,20),intent,s)==0,"bad measurement");
        Check(Offset(glyph,new Rect2(600,235,650,90),s)==0,"avoid excessive travel");
        Check(Offset(new Rect2(1170,240,90,127),new Rect2(1180,260,65,50),s)<0,"right edge fallback");
        Check(Offset(new Rect2(20,240,90,127),new Rect2(30,260,65,50),s,false)>0,"left edge fallback");
        Check(Offset(new Rect2(925,0,72,285),intent,s)==0,"top edge");
        Check(RicochetNumber.Offset(glyph,intent,new Rect2(870,200,160,200),s,true)==0,"neither fits");
        foreach(float ratio in new[] { .50f,.75f,1f,1.25f,1.5f,2f,3f })
        foreach(bool right in new[]{true,false})
        foreach(int x in new[]{-10,0,10})
        foreach(int y in new[]{-5,0,5})
        {
            var g=Scaled(new Rect2(glyph.Position + new Vector2(x,y)*s,glyph.Size),ratio);
            var i=Scaled(intent,ratio);
            var port=Scaled(frame,ratio);
            var scale=s*ratio;
            float units=RicochetNumber.Offset(g,i,port,scale,right);
            var moved=new Rect2(g.Position + Vector2.Right*units*scale,g.Size);
            Check((right?units>0:units<0) && !moved.Intersects(i) && port.Encloses(moved),"scaled jitter");
            Check(RicochetNumber.Offset(moved,i,port,scale,right)==0,"idempotent");
            // Outward clearance after up to 400ms of the native speed bound.
            var after=new Rect2(moved.Position+Vector2.Right*(right?-40:40)*scale,moved.Size);
            Check(!after.Intersects(i),"horizontal drift guard");
        }
        foreach (float ratio in new[] { .5f,1f,1.5f,2f })
        {
            var g=Scaled(glyph,ratio);var o=Scaled(intent,ratio);
            foreach(bool right in new[]{true,false})
            {
                float outer=RicochetNumber.Offset(g,o,Scaled(frame,ratio),ratio*s,right,true);
                float inner=RicochetNumber.Offset(g,o,Scaled(frame,ratio),ratio*s,right,false);
                Check((outer>0)==right && Math.Abs(outer)<=280 && Math.Abs(outer)>Math.Abs(inner),"outer lane");
                Check(Math.Abs(g.GetCenter().X+outer*ratio*s-o.GetCenter().X-(right?260:-260)*ratio*s)<.001f,"lane spacing");
            }
        }
        Check(RicochetNumber.Offset(glyph,intent,new Rect2(0,0,1130,720),s,true,true)==dx,"fallback within same side");
        Check(RicochetNumber.Offset(new Rect2(600,200,60,160),intent,frame,s,true,true)==0,"clear glyph left in place");
        foreach (bool right in new[] { true, false })
        {
            float near = Offset(glyph, intent, s, right);
            float far = RicochetNumber.Offset(glyph, intent, frame, s, right, true);
            Check((right ? far > near : far < near) && Math.Abs(far) <= 280, "outer lane");
            var first = new Rect2(glyph.Position + Vector2.Right * far * s, glyph.Size);
            var third = new Rect2(glyph.Position + Vector2.Right * near * s, glyph.Size);
            Check(!first.Intersects(third) && !first.Intersects(intent), "separate repeat");
            Check(frame.Encloses(first), "inside viewport");
        }
        var rim = new Rect2(1170, 240, 90, 127);
        Check(RicochetNumber.Offset(rim, new Rect2(1180, 260, 65, 50), frame, s, true, true) < 0,
              "wide lane near edge");
        Check(RicochetNumber.Offset(glyph, intent, new Rect2(870,200,160,200),s,true,true)==0,
              "wide lane without room");
        Console.WriteLine($"PASS {checks} synthetic geometry checks, sample dx={dx:F1} game units. No game or Godot engine launched.");
    }
}
