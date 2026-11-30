package {
    import flash.events.Event;
    import flash.events.IOErrorEvent;
    import flash.events.SecurityErrorEvent;
    import flash.media.Sound;
    import flash.net.URLRequest;

    public final class InterfaceSounds {
        public static const MENU_SELECT:String = "Menu Select";
        public static const BATTLE_SELECT:String = "gui_a_button";
        public static const BATTLE_BACK:String = "gui_b_button";

        private var clips:Object = {};

        public function preload():void {
            loadClip(MENU_SELECT);
            loadClip(BATTLE_SELECT);
            loadClip(BATTLE_BACK);
        }

        public function play(name:String):void {
            var clip:Sound = clips[name] as Sound;
            if (clip != null) clip.play();
        }

        private function loadClip(name:String):void {
            if (clips[name] != null) return;
            var clip:Sound = new Sound();
            var url:String = "../resource/SFX/" + encodeURIComponent(name) + ".mp3";
            var reportError:Function = function(event:Event):void {
                delete clips[name];
                trace("[Steel Echo] Unable to load " + url + ": " + event);
            };
            clips[name] = clip;
            clip.addEventListener(IOErrorEvent.IO_ERROR, reportError);
            clip.addEventListener(SecurityErrorEvent.SECURITY_ERROR, reportError);
            clip.load(new URLRequest(url));
        }
    }
}
