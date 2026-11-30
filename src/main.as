package {
    import flash.display.DisplayObject;
    import flash.display.DisplayObjectContainer;
    import flash.display.MovieClip;
    import flash.display.SimpleButton;
    import flash.display.Stage;
    import flash.events.Event;
    import flash.events.MouseEvent;
    import flash.geom.ColorTransform;
    import flash.geom.Point;
    import flash.geom.Rectangle;

    public class main extends MovieClip {
        private static const MENU:int = 227;
        private static const SETTINGS_TRANSITION:int = 228;
        private static const SETTINGS:int = 259;
        private static const RETURN_TRANSITION:int = 260;
        private static const RETURN_END:int = 292;

        private var menuStage:Stage;
        private var lastMenuPress:MouseEvent;
        private var configControl:SimpleButton;
        private var exitControl:SimpleButton;
        private var hoveredControl:SimpleButton;
        private var normalColor:ColorTransform;
        private var pointerInside:Boolean = true;

        public function main() {
            addFrameScript(MENU - 1, openMainMenu, SETTINGS - 1, openSettings,
                RETURN_END - 1, finishReturn);
            addEventListener(Event.ADDED_TO_STAGE, attachMenuInput);
            addEventListener(Event.REMOVED_FROM_STAGE, detachMenuInput);
            if (stage != null) attachMenuInput();
        }

        private function handleMenuPress(event:MouseEvent):void {
            var frame:int = currentFrame;
            if ((frame != MENU && frame != SETTINGS) || event == lastMenuPress) return;
            lastMenuPress = event;

            // Use Flash's target when available. The coordinate check also works
            // when a camera layer or a foreground clip receives the event instead.
            var hit:SimpleButton = event.target as SimpleButton;
            var name:String = hit == null ? "" : hit.name;
            if (frame == MENU) {
                if (name == "Config_Button" ||
                    (name != "Button_Start" && containsButton("Config_Button", 1390, event))) {
                    clearMenuHover();
                    gotoAndPlay(SETTINGS_TRANSITION);
                }
            } else if (name == "Exit_Button" || containsButton("Exit_Button", 1380, event)) {
                clearMenuHover();
                gotoAndPlay(RETURN_TRANSITION);
            }
        }

        private function containsButton(name:String, width:Number, event:MouseEvent,
                                        height:Number = 188):Boolean {
            return pointerOnButton(findInstance(this, name), width, height, event.stageX, event.stageY);
        }

        private function pointerOnButton(button:DisplayObject, width:Number, height:Number,
                                         stageX:Number, stageY:Number):Boolean {
            if (button == null || !button.visible) return false;
            // Get the projected footprint from the actual button instance.
            var corners:Array = [
                button.localToGlobal(new Point(0, 0)),
                button.localToGlobal(new Point(width, 0)),
                button.localToGlobal(new Point(width, height)),
                button.localToGlobal(new Point(0, height))
            ];
            var left:Number = corners[0].x;
            var top:Number = corners[0].y;
            var right:Number = left;
            var bottom:Number = top;
            for each (var corner:Point in corners) {
                left = Math.min(left, corner.x);
                top = Math.min(top, corner.y);
                right = Math.max(right, corner.x);
                bottom = Math.max(bottom, corner.y);
            }
            return new Rectangle(left, top, right - left, bottom - top)
                .contains(stageX, stageY);
        }

        private function findInstance(container:DisplayObjectContainer, name:String):DisplayObject {
            var match:DisplayObject = container.getChildByName(name);
            if (match != null) return match;
            for (var i:int = 0; i < container.numChildren; i++) {
                var group:DisplayObjectContainer = container.getChildAt(i) as DisplayObjectContainer;
                if (group == null) continue;
                match = findInstance(group, name);
                if (match != null) return match;
            }
            return null;
        }

        private function openMainMenu():void {
            stop();
            addEventListener(Event.EXIT_FRAME, syncMenuPointer);
        }

        private function openSettings():void {
            stop();
            addEventListener(Event.EXIT_FRAME, syncMenuPointer);
        }

        private function syncMenuPointer(event:Event):void {
            removeEventListener(Event.EXIT_FRAME, syncMenuPointer);
            refreshMenuHover();
        }

        private function clearMenuHover():void {
            setMenuHover(null);
            configControl = null;
            exitControl = null;
        }

        private function refreshMenuHover():void {
            if ((currentFrame != MENU && currentFrame != SETTINGS) ||
                !pointerInside || menuStage == null) {
                clearMenuHover();
                return;
            }

            var x:Number = menuStage.mouseX;
            var y:Number = menuStage.mouseY;
            if (currentFrame == SETTINGS) {
                if (exitControl == null || exitControl.stage != menuStage) {
                    exitControl = findInstance(this, "Exit_Button") as SimpleButton;
                }
                setMenuHover(pointerOnButton(exitControl, 1380, 188, x, y) ? exitControl : null);
                return;
            }

            if (configControl == null || configControl.stage != menuStage) {
                configControl = findInstance(this, "Config_Button") as SimpleButton;
            }
            setMenuHover(pointerOnButton(configControl, 1390, 188, x, y) ? configControl : null);
        }

        private function setMenuHover(button:SimpleButton):void {
            if (button == hoveredControl) return;
            if (hoveredControl != null) hoveredControl.transform.colorTransform = normalColor;
            hoveredControl = button;
            normalColor = null;
            if (button == null) return;

            // Tint the instance without moving or reusing artwork between button states.
            normalColor = button.transform.colorTransform;
            button.transform.colorTransform = new ColorTransform(0, 0, 0,
                normalColor.alphaMultiplier, 255, 255, 255, normalColor.alphaOffset);
        }

        private function handleMenuPointerMove(event:MouseEvent):void {
            pointerInside = true;
            refreshMenuHover();
        }

        private function handleMenuPointerLeave(event:Event):void {
            pointerInside = false;
            setMenuHover(null);
        }

        private function finishReturn():void {
            stop();
            // Display the last frame of the closing transition before returning.
            addEventListener(Event.ENTER_FRAME, resumeMenu);
        }

        private function resumeMenu(event:Event):void {
            removeEventListener(Event.ENTER_FRAME, resumeMenu);
            if (currentFrame == RETURN_END) gotoAndStop(MENU);
        }

        private function attachMenuInput(event:Event = null):void {
            if (menuStage != null) return;
            menuStage = stage;
            menuStage.addEventListener(Event.DEACTIVATE, handleMenuPointerLeave);
            menuStage.addEventListener(Event.MOUSE_LEAVE, handleMenuPointerLeave);
            menuStage.addEventListener(MouseEvent.MOUSE_MOVE, handleMenuPointerMove);
            // Capture catches button/child targets; bubbling also covers Stage itself.
            menuStage.addEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress, true);
            menuStage.addEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress);
        }

        private function detachMenuInput(event:Event):void {
            removeEventListener(Event.ENTER_FRAME, resumeMenu);
            if (menuStage == null) return;
            menuStage.removeEventListener(Event.DEACTIVATE, handleMenuPointerLeave);
            menuStage.removeEventListener(Event.MOUSE_LEAVE, handleMenuPointerLeave);
            menuStage.removeEventListener(MouseEvent.MOUSE_MOVE, handleMenuPointerMove);
            removeEventListener(Event.EXIT_FRAME, syncMenuPointer);
            clearMenuHover();
            menuStage.removeEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress, true);
            menuStage.removeEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress);
            menuStage = null;
            lastMenuPress = null;
            pointerInside = true;
        }
    }
}
