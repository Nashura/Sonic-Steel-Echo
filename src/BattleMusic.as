package {
    import flash.events.Event;
    import flash.events.IOErrorEvent;
    import flash.events.SecurityErrorEvent;
    import flash.events.TimerEvent;
    import flash.media.Sound;
    import flash.media.SoundChannel;
    import flash.media.SoundTransform;
    import flash.net.URLRequest;
    import flash.utils.Timer;
    import flash.utils.getTimer;

    public final class BattleMusic {
        private var url:String;
        private var track:Sound;
        private var channel:SoundChannel;
        private var requested:Boolean;
        private var loaded:Boolean;
        private var fading:Timer;
        private var fadeStarted:int;
        private var fadeDuration:int;

        public function BattleMusic(fileName:String = "MechaBattleTheme.mp3") {
            url = "../resource/Music/" + fileName;
        }

        public function start():void {
            requested = true;
            if (track == null) {
                track = new Sound();
                track.addEventListener(Event.COMPLETE, handleLoaded);
                track.addEventListener(IOErrorEvent.IO_ERROR, handleLoadError);
                track.addEventListener(SecurityErrorEvent.SECURITY_ERROR, handleLoadError);
                track.load(new URLRequest(url));
            } else {
                playIfReady();
            }
        }

        public function fadeOut(milliseconds:int = 600):void {
            if (channel == null || milliseconds <= 0) {
                stop();
                return;
            }
            if (fading != null) return;
            fadeStarted = getTimer();
            fadeDuration = milliseconds;
            fading = new Timer(25);
            fading.addEventListener(TimerEvent.TIMER, handleFadeTick);
            fading.start();
        }

        public function stop():void {
            requested = false;
            if (fading != null) {
                fading.stop();
                fading.removeEventListener(TimerEvent.TIMER, handleFadeTick);
                fading = null;
            }
            if (channel == null) return;
            channel.removeEventListener(Event.SOUND_COMPLETE, handleTrackComplete);
            channel.stop();
            channel = null;
        }

        private function handleLoaded(event:Event):void {
            clearLoadListeners();
            loaded = true;
            playIfReady();
        }

        private function handleLoadError(event:Event):void {
            clearLoadListeners();
            track = null;
            trace("[Steel Echo] Unable to load " + url + ": " + event);
        }

        private function clearLoadListeners():void {
            track.removeEventListener(Event.COMPLETE, handleLoaded);
            track.removeEventListener(IOErrorEvent.IO_ERROR, handleLoadError);
            track.removeEventListener(SecurityErrorEvent.SECURITY_ERROR, handleLoadError);
        }

        private function playIfReady():void {
            if (!requested || !loaded || channel != null) return;
            channel = track.play();
            if (channel != null) channel.addEventListener(Event.SOUND_COMPLETE, handleTrackComplete);
        }

        private function handleTrackComplete(event:Event):void {
            if (event.currentTarget != channel) return;
            channel.removeEventListener(Event.SOUND_COMPLETE, handleTrackComplete);
            channel = null;
            if (fading == null) playIfReady();
            else stop();
        }

        private function handleFadeTick(event:TimerEvent):void {
            var gain:Number = 1 - (getTimer() - fadeStarted) / fadeDuration;
            if (gain <= 0) {
                stop();
            } else if (channel != null) {
                channel.soundTransform = new SoundTransform(gain);
            }
        }
    }
}
