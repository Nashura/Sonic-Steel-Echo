package {
    import flash.display.DisplayObject;
    import flash.display.DisplayObjectContainer;
    import flash.display.MovieClip;
    import flash.display.SimpleButton;
    import flash.display.Sprite;
    import flash.display.Stage;
    import flash.events.Event;
    import flash.events.KeyboardEvent;
    import flash.events.MouseEvent;
    import flash.geom.ColorTransform;
    import flash.geom.Point;
    import flash.geom.Rectangle;
    import flash.text.TextField;
    import flash.text.TextFormat;
    import flash.text.TextFormatAlign;
    import flash.ui.Keyboard;

    public class main extends MovieClip {
        private static const MENU:int = 227;
        private static const SETTINGS_TRANSITION:int = 228;
        private static const SETTINGS:int = 259;
        private static const RETURN_TRANSITION:int = 260;
        private static const RETURN_END:int = 292;
        private static const INTRO:int = 293;
        private static const INTRO_SKIP:int = 4051;
        private static const BATTLE_INTRO:int = 4216;
        private static const BATTLE_MENU:int = 4254;
        private static const POW_MENU:int = 4255;
        private static const SONIC_ATTACK:int = 4256;
        private static const SONIC_ATTACK_END:int = 4378;
        private static const MECHA_ATTACK_END:int = 4498;

        private static const MAX_SONIC_HP:int = 720;
        private static const MAX_SONIC_MP:int = 175;
        private static const MAX_MECHA_HP:int = 5500;
        private static const HOMING_ATTACK:int = 480;
        private static const MECHA_PHASE_THRESHOLD:int = 2750;
        private static const PHASE_ONE:Array = [0, 1, 0, 2];
        private static const PHASE_TWO:Array = [1, 2, 0];
        private static const MECHA_DAMAGE:Array = [100, 120, 170];

        private var keyboardStage:Stage;
        private var enterPressed:Boolean;
        private var lastMenuPress:MouseEvent;
        private var startControl:SimpleButton;
        private var configControl:SimpleButton;
        private var exitControl:SimpleButton;
        private var hoveredControl:SimpleButton;
        private var normalColor:ColorTransform;
        private var pointerInside:Boolean = true;
        private var sonicHP:int = MAX_SONIC_HP;
        private var sonicMP:int = MAX_SONIC_MP;
        private var mechaHP:int = MAX_MECHA_HP;
        private var mechaSecondPhase:Boolean;
        private var mechaMoveIndex:int = 0;
        private var mechaMove:int = 0;
        private var attackInProgress:Boolean;
        private var demoEnded:Boolean;
        private var battleOverlay:Sprite;
        private var battleMessage:TextField;
        private var sonicHPFill:DisplayObject;
        private var sonicMPFill:DisplayObject;
        private var mechaHPFill:DisplayObject;

        private var battleMusic:BattleMusic = new BattleMusic();
        private var menuMusic:BattleMusic = new BattleMusic("MainMenuOST.mp3");
        private var interfaceSounds:InterfaceSounds = new InterfaceSounds();

        private function startBattleMusic():void {
            battleMusic.start();
        }

        private function stopBattleMusic():void {
            battleMusic.stop();
        }

        public function main() {
            addFrameScript(MENU - 1, openMainMenu, SETTINGS - 1, openSettings,
                RETURN_END - 1, finishReturn, BATTLE_INTRO - 1, startBattleMusic,
                BATTLE_MENU - 1, showBattleMenu,
                POW_MENU - 1, showBattleMenu, SONIC_ATTACK_END - 1, resolveSonicAttack,
                MECHA_ATTACK_END - 1, resolveMechaAttack);
            trace("[Steel Echo] Menu input ready");
            addEventListener(Event.ADDED_TO_STAGE, attachKeyboard);
            addEventListener(Event.REMOVED_FROM_STAGE, detachKeyboard);
            if (stage != null) attachKeyboard();
        }

        private function handleMenuPress(event:MouseEvent):void {
            var frame:int = currentFrame;
            if ((frame != MENU && frame != SETTINGS && frame != BATTLE_MENU) ||
                event == lastMenuPress) return;
            lastMenuPress = event;
            if (frame == BATTLE_MENU) {
                handleBattlePress(event);
                return;
            }

            // Use Flash's target when available. The coordinate check also works
            // when a camera layer or a foreground clip receives the event instead.
            var hit:SimpleButton = event.target as SimpleButton;
            var name:String = hit == null ? "" : hit.name;
            trace("[Steel Echo] Menu press " + frame + " at " + event.stageX + ", " + event.stageY +
                "; target=" + (name == "" ? "(other)" : name));
            if (frame == MENU) {
                if (name == "Button_Start") {
                    leaveMainMenu(INTRO);
                } else if (name == "Config_Button") {
                    leaveMainMenu(SETTINGS_TRANSITION);
                } else if (containsButton("Button_Start", 1480, event)) {
                    leaveMainMenu(INTRO);
                } else if (containsButton("Config_Button", 1390, event)) {
                    leaveMainMenu(SETTINGS_TRANSITION);
                }
            } else if (name == "Exit_Button" || containsButton("Exit_Button", 1380, event)) {
                interfaceSounds.play(InterfaceSounds.MENU_SELECT);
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
            menuMusic.start();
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

        private function leaveMainMenu(frame:int):void {
            interfaceSounds.play(InterfaceSounds.MENU_SELECT);
            clearMenuHover();
            if (frame == INTRO) menuMusic.fadeOut();
            gotoAndPlay(frame);
        }

        private function clearMenuHover():void {
            setMenuHover(null);
            startControl = null;
            configControl = null;
            exitControl = null;
        }

        private function refreshMenuHover():void {
            if ((currentFrame != MENU && currentFrame != SETTINGS) ||
                !pointerInside || keyboardStage == null) {
                clearMenuHover();
                return;
            }

            var x:Number = keyboardStage.mouseX;
            var y:Number = keyboardStage.mouseY;
            if (currentFrame == SETTINGS) {
                if (exitControl == null || exitControl.stage != keyboardStage) {
                    exitControl = findInstance(this, "Exit_Button") as SimpleButton;
                }
                setMenuHover(pointerOnButton(exitControl, 1380, 188, x, y) ? exitControl : null);
                return;
            }

            if (startControl == null || startControl.stage != keyboardStage) {
                startControl = findInstance(this, "Button_Start") as SimpleButton;
            }
            if (configControl == null || configControl.stage != keyboardStage) {
                configControl = findInstance(this, "Config_Button") as SimpleButton;
            }
            if (pointerOnButton(startControl, 1480, 188, x, y)) {
                setMenuHover(startControl);
            } else if (pointerOnButton(configControl, 1390, 188, x, y)) {
                setMenuHover(configControl);
            } else {
                setMenuHover(null);
            }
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

        private function handleInputDeactivate(event:Event):void {
            handleMenuPointerLeave(event);
            resetEnter();
        }

        private function showBattleMenu():void {
            stop();
            refreshBattleGauges();
            updateBattleMessage();
            // Animate can replace a camera-layer child after the frame script runs.
            addEventListener(Event.EXIT_FRAME, refreshBattleGauges);
        }

        private function refreshBattleGauges(event:Event = null):void {
            if (currentFrame != BATTLE_MENU && currentFrame != POW_MENU) {
                removeEventListener(Event.EXIT_FRAME, refreshBattleGauges);
                return;
            }
            if (sonicHPFill == null || sonicHPFill.stage == null) {
                var sonicBar:DisplayObjectContainer = findInstance(this, "HPBAR_Sonic") as DisplayObjectContainer;
                if (sonicBar != null) {
                    sonicHPFill = sonicBar.getChildByName("SonicHPFill");
                    sonicMPFill = sonicBar.getChildByName("SonicMPFill");
                }
            }
            if (mechaHPFill == null || mechaHPFill.stage == null) {
                var mechaBar:DisplayObjectContainer = findInstance(this, "HPBar_Mecha") as DisplayObjectContainer;
                if (mechaBar != null) mechaHPFill = mechaBar.getChildByName("MechaHPFill");
            }
            setGauge(sonicHPFill, sonicHP, MAX_SONIC_HP);
            setGauge(sonicMPFill, sonicMP, MAX_SONIC_MP);
            setGauge(mechaHPFill, mechaHP, MAX_MECHA_HP);
        }

        private function setGauge(fill:DisplayObject, amount:int, maximum:int):void {
            if (fill == null || fill.stage == null) return;
            var scale:Number = Number(amount) / maximum;
            if (fill.visible != (amount > 0)) fill.visible = amount > 0;
            if (Math.abs(fill.scaleX - scale) > 0.0001) fill.scaleX = scale;
        }

        private function handleBattlePress(event:MouseEvent):void {
            if (attackInProgress || demoEnded) return;
            if (containsButton("Button_Attack", 1254, event, 216)) {
                attackInProgress = true;
                hideBattleOverlay();
                gotoAndPlay(SONIC_ATTACK);
            } else if (containsButton("Button_POWMoves", 1248, event, 215)) {
                interfaceSounds.play(InterfaceSounds.BATTLE_SELECT);
                gotoAndStop(POW_MENU);
            }
        }

        private function resolveSonicAttack():void {
            if (!attackInProgress || demoEnded) return;
            var percent:int = 95 + Math.floor(Math.random() * 11);
            var damage:int = Math.floor(HOMING_ATTACK * percent / 100);
            mechaHP = Math.max(0, mechaHP - damage);
            if (mechaHP == 0) {
                finishBattleRound();
            }
            // On a surviving Mecha-Sonic, frame 4379 follows naturally.
        }

        private function resolveMechaAttack():void {
            if (!attackInProgress || demoEnded) return;
            sonicHP = Math.max(0, sonicHP - int(MECHA_DAMAGE[mechaMove]));
            if (sonicHP > 0) planNextMechaMove();
            finishBattleRound();
        }

        private function planNextMechaMove():void {
            if (!mechaSecondPhase && mechaHP <= MECHA_PHASE_THRESHOLD) {
                mechaSecondPhase = true;
                mechaMoveIndex = 0;
            } else {
                mechaMoveIndex++;
            }
            var cycle:Array = mechaSecondPhase ? PHASE_TWO : PHASE_ONE;
            mechaMove = int(cycle[mechaMoveIndex % cycle.length]);
        }

        private function finishBattleRound():void {
            stop();
            addEventListener(Event.ENTER_FRAME, afterBattleAnimation);
        }

        private function afterBattleAnimation(event:Event):void {
            removeEventListener(Event.ENTER_FRAME, afterBattleAnimation);
            attackInProgress = false;
            if (sonicHP == 0 || mechaHP == 0) {
                demoEnded = true;
                stopBattleMusic();
                updateBattleMessage();
            } else {
                gotoAndStop(BATTLE_MENU);
            }
        }

        private function updateBattleMessage(event:Event = null):void {
            if (keyboardStage == null) return;
            if (!demoEnded && (currentFrame != BATTLE_MENU && currentFrame != POW_MENU || mechaMove == 0)) {
                hideBattleOverlay();
                return;
            }
            if (battleOverlay == null) {
                battleOverlay = new Sprite();
                battleOverlay.mouseEnabled = false;
                battleOverlay.mouseChildren = false;
                battleMessage = new TextField();
                battleMessage.selectable = false;
                battleMessage.mouseEnabled = false;
                battleOverlay.addChild(battleMessage);
            }
            if (battleOverlay.parent == null) keyboardStage.addChild(battleOverlay);

            var width:Number = keyboardStage.stageWidth;
            var height:Number = keyboardStage.stageHeight;
            var fontSize:int = Math.round(height * (demoEnded ? 0.065 : 0.032));
            battleOverlay.graphics.clear();
            battleOverlay.graphics.beginFill(0, demoEnded ? 1 : 0.8);
            if (demoEnded) {
                battleOverlay.graphics.drawRect(0, 0, width, height);
            } else {
                battleOverlay.graphics.drawRect(width * 0.18, height * 0.875, width * 0.64, fontSize * 1.6);
            }
            battleOverlay.graphics.endFill();

            var format:TextFormat = new TextFormat("_sans", fontSize, demoEnded ? 0xFFFFFF : 0xFADB49, true);
            format.align = TextFormatAlign.CENTER;
            battleMessage.defaultTextFormat = format;
            battleMessage.width = width;
            battleMessage.height = fontSize * 1.6;
            battleMessage.y = demoEnded ? (height - battleMessage.height) / 2 : height * 0.875;
            battleMessage.text = demoEnded ? "Конец демо" : "Меха-Соник готовит спецатаку № " + mechaMove;
        }

        private function hideBattleOverlay():void {
            if (battleOverlay != null && battleOverlay.parent != null) {
                battleOverlay.parent.removeChild(battleOverlay);
            }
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

        private function attachKeyboard(event:Event = null):void {
            if (keyboardStage != null) return;
            keyboardStage = stage;
            interfaceSounds.preload();
            keyboardStage.addEventListener(KeyboardEvent.KEY_DOWN, handleKeyDown);
            keyboardStage.addEventListener(KeyboardEvent.KEY_UP, handleKeyUp);
            keyboardStage.addEventListener(Event.DEACTIVATE, handleInputDeactivate);
            keyboardStage.addEventListener(Event.MOUSE_LEAVE, handleMenuPointerLeave);
            keyboardStage.addEventListener(MouseEvent.MOUSE_MOVE, handleMenuPointerMove);
            keyboardStage.addEventListener(Event.RESIZE, updateBattleMessage);
            // Capture catches button/child targets; bubbling also covers Stage itself.
            keyboardStage.addEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress, true);
            keyboardStage.addEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress);
        }

        private function detachKeyboard(event:Event):void {
            removeEventListener(Event.ENTER_FRAME, resumeMenu);
            removeEventListener(Event.ENTER_FRAME, afterBattleAnimation);
            removeEventListener(Event.EXIT_FRAME, refreshBattleGauges);
            stopBattleMusic();
            menuMusic.stop();
            hideBattleOverlay();
            if (keyboardStage == null) return;
            keyboardStage.removeEventListener(KeyboardEvent.KEY_DOWN, handleKeyDown);
            keyboardStage.removeEventListener(KeyboardEvent.KEY_UP, handleKeyUp);
            keyboardStage.removeEventListener(Event.DEACTIVATE, handleInputDeactivate);
            keyboardStage.removeEventListener(Event.MOUSE_LEAVE, handleMenuPointerLeave);
            keyboardStage.removeEventListener(MouseEvent.MOUSE_MOVE, handleMenuPointerMove);
            removeEventListener(Event.EXIT_FRAME, syncMenuPointer);
            clearMenuHover();
            keyboardStage.removeEventListener(Event.RESIZE, updateBattleMessage);
            keyboardStage.removeEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress, true);
            keyboardStage.removeEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress);
            keyboardStage = null;
            resetEnter();
        }

        private function handleKeyDown(event:KeyboardEvent):void {
            if (event.keyCode == Keyboard.ESCAPE && currentFrame == POW_MENU && !demoEnded) {
                interfaceSounds.play(InterfaceSounds.BATTLE_BACK);
                gotoAndStop(BATTLE_MENU);
                return;
            }
            if (event.keyCode != Keyboard.ENTER || enterPressed) return;
            enterPressed = true;
            if (currentFrame >= INTRO && currentFrame < INTRO_SKIP) {
                gotoAndPlay(INTRO_SKIP);
            }
        }

        private function handleKeyUp(event:KeyboardEvent):void {
            if (event.keyCode == Keyboard.ENTER) resetEnter();
        }

        private function resetEnter(event:Event = null):void {
            enterPressed = false;
        }
    }
}
