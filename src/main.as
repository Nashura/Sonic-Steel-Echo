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
    import flash.geom.Point;
    import flash.geom.Rectangle;
    import flash.text.TextField;
    import flash.text.TextFormat;
    import flash.text.TextFormatAlign;
    import flash.ui.Keyboard;
    import flash.utils.clearTimeout;
    import flash.utils.getTimer;
    import flash.utils.setTimeout;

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
        private static const MECHA_ATTACK:int = 4379;
        private static const MECHA_ATTACK_END:int = 4498;
        private static const SPIN_DASH:int = 4499;
        private static const SPIN_DASH_END:int = 4695;
        private static const PHANTOM_RUSH:int = 4696;
        private static const PHANTOM_RUSH_END:int = 5312;
        private static const HOMING_SHOT:int = 5313;
        private static const HOMING_SHOT_END:int = 5450;
        private static const HEAL:int = 5451;
        private static const HEAL_END:int = 5553;
        private static const MECHA_SPECIAL:int = 5554;
        private static const MECHA_SPECIAL_END:int = 5764;

        private static const MAX_SONIC_HP:int = 720;
        private static const MAX_SONIC_MP:int = 175;
        private static const MAX_MECHA_HP:int = 5500;
        private static const HOMING_ATTACK:int = 480;
        private static const SPIN_DASH_POWER:int = 720;
        private static const SPIN_DASH_COST:int = 20;
        private static const PHANTOM_RUSH_POWER:int = 1040;
        private static const PHANTOM_RUSH_COST:int = 35;
        private static const HOMING_SHOT_POWER:int = 600;
        private static const HOMING_SHOT_COST:int = 15;
        private static const HOMING_SHOT_REDUCTION:int = 60;
        private static const HEAL_COST:int = 15;
        private static const HEAL_AMOUNT:int = 260;
        private static const HOMING_ATTACK_IMPACT:int = 4369;
        private static const MECHA_ATTACK_IMPACT:int = 4489;
        private static const SPIN_DASH_IMPACT:int = 4689;
        private static const PHANTOM_RUSH_IMPACT:int = 5305;
        private static const HOMING_SHOT_IMPACT:int = 5441;
        private static const HEAL_IMPACT:int = 5538;
        private static const MECHA_SPECIAL_IMPACT:int = 5753;
        private static const IMPACT_GLYPHS:String = "0123456789+-";
        private static const IMPACT_ADVANCE:Number = 26;
        private static const IMPACT_HOLD_MS:int = 1100;
        private static const IMPACT_FADE_MS:int = 300;
        private static const SONIC_IMPACT_TARGET:String = "SonicImpactTarget";
        private static const MECHA_IMPACT_TARGET:String = "MechaImpactTarget";
        private static const MECHA_PHASE_THRESHOLD:int = 2750;
        private static const PHASE_ONE:Array = [0, 1, 0, 2];
        private static const PHASE_TWO:Array = [1, 2, 0];
        private static const MECHA_DAMAGE:Array = [100, 120, 170];

        private var keyboardStage:Stage;
        private var enterPressed:Boolean;
        private var lastMenuPress:MouseEvent;
        private var sonicHP:int = MAX_SONIC_HP;
        private var sonicMP:int = MAX_SONIC_MP;
        private var mechaHP:int = MAX_MECHA_HP;
        private var mechaSecondPhase:Boolean;
        private var mechaMoveIndex:int = 0;
        private var mechaMove:int = 0;
        private var attackInProgress:Boolean;
        private var sonicActionPower:int;
        private var counterReduction:int;
        private var attackEndFrame:int;
        private var impactStartFrame:int;
        private var impactHoldStarted:int = -1;
        private var impactTimeout:uint;
        private var impactTarget:String;
        private var impactLabel:Sprite;
        private var demoEnded:Boolean;
        private var battleNotice:String = "";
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
                POW_MENU - 1, showBattleMenu,
                HOMING_ATTACK_IMPACT - 1, resolveSonicAction, SONIC_ATTACK_END - 1, finishAttack,
                SPIN_DASH_IMPACT - 1, resolveSonicAction, SPIN_DASH_END - 1, finishAttack,
                PHANTOM_RUSH_IMPACT - 1, resolveSonicAction, PHANTOM_RUSH_END - 1, finishAttack,
                HOMING_SHOT_IMPACT - 1, resolveSonicAction, HOMING_SHOT_END - 1, finishAttack,
                HEAL_IMPACT - 1, resolveSonicAction, HEAL_END - 1, finishAttack,
                MECHA_ATTACK_IMPACT - 1, resolveMechaAttack, MECHA_ATTACK_END - 1, finishAttack,
                MECHA_SPECIAL_IMPACT - 1, resolveMechaAttack, MECHA_SPECIAL_END - 1, finishAttack);
            trace("[Steel Echo] Menu input ready (MOUSE_DOWN)");
            addEventListener(Event.ADDED_TO_STAGE, attachKeyboard);
            addEventListener(Event.REMOVED_FROM_STAGE, detachKeyboard);
            if (stage != null) attachKeyboard();
        }

        private function handleMenuPress(event:MouseEvent):void {
            var frame:int = currentFrame;
            if ((frame != MENU && frame != SETTINGS && frame != BATTLE_MENU &&
                frame != POW_MENU) || event == lastMenuPress) return;
            lastMenuPress = event;
            if (frame == BATTLE_MENU || frame == POW_MENU) {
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
                gotoAndPlay(RETURN_TRANSITION);
            }
        }

        private function containsButton(name:String, width:Number, event:MouseEvent,
                                        height:Number = 188):Boolean {
            return pointerOnButton(findInstance(this, name), new Rectangle(0, 0, width, height),
                event.stageX, event.stageY);
        }

        private function pointerOnButton(button:DisplayObject, bounds:Rectangle,
                                         stageX:Number, stageY:Number):Boolean {
            if (button == null || !button.visible) return false;
            // Get the projected footprint from the actual button instance.
            var corners:Array = [
                button.localToGlobal(new Point(bounds.left, bounds.top)),
                button.localToGlobal(new Point(bounds.right, bounds.top)),
                button.localToGlobal(new Point(bounds.right, bounds.bottom)),
                button.localToGlobal(new Point(bounds.left, bounds.bottom))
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
        }

        private function openSettings():void {
            stop();
        }

        private function leaveMainMenu(frame:int):void {
            interfaceSounds.play(InterfaceSounds.MENU_SELECT);
            if (frame == INTRO) menuMusic.fadeOut();
            gotoAndPlay(frame);
        }

        private function showBattleMenu():void {
            stop();
            battleNotice = "";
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
            if (sonicHPFill == null || sonicHPFill.stage == null ||
                sonicMPFill == null || sonicMPFill.stage == null) {
                var sonicBar:DisplayObjectContainer = findInstance(this, "HPBAR_Sonic") as DisplayObjectContainer;
                if (sonicBar != null) {
                    sonicHPFill = findInstance(sonicBar, "SonicHPFill");
                    sonicMPFill = findInstance(sonicBar, "SonicMPFill");
                }
            }
            if (mechaHPFill == null || mechaHPFill.stage == null) {
                var mechaBar:DisplayObjectContainer = findInstance(this, "HPBar_Mecha") as DisplayObjectContainer;
                if (mechaBar != null) mechaHPFill = findInstance(mechaBar, "MechaHPFill");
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
            if (currentFrame == POW_MENU) {
                if (hitBattleAction("Button_Spindash", event)) {
                    beginSonicAction(SPIN_DASH, SPIN_DASH_END, SPIN_DASH_COST, SPIN_DASH_POWER);
                } else if (hitBattleAction("Button_PhantomRush", event)) {
                    beginSonicAction(PHANTOM_RUSH, PHANTOM_RUSH_END, PHANTOM_RUSH_COST, PHANTOM_RUSH_POWER);
                } else if (hitBattleAction("Button_HomingShot", event)) {
                    beginSonicAction(HOMING_SHOT, HOMING_SHOT_END, HOMING_SHOT_COST, HOMING_SHOT_POWER);
                }
                return;
            }

            if (containsButton("Button_Attack", 1254, event, 216)) {
                beginSonicAction(SONIC_ATTACK, SONIC_ATTACK_END, 0, HOMING_ATTACK);
            } else if (containsButton("Button_POWMoves", 1248, event, 215)) {
                interfaceSounds.play(InterfaceSounds.BATTLE_SELECT);
                gotoAndStop(POW_MENU);
            } else if (hitBattleAction("Button_Heal", event)) {
                beginSonicAction(HEAL, HEAL_END, HEAL_COST, 0);
            }
        }

        private function hitBattleAction(name:String, event:MouseEvent):Boolean {
            var button:DisplayObject = findInstance(this, name);
            return button != null && pointerOnButton(button, button.getBounds(button),
                event.stageX, event.stageY);
        }

        private function beginSonicAction(frame:int, endFrame:int, mpCost:int, power:int):void {
            if (sonicMP < mpCost) {
                battleNotice = "Недостаточно MP";
                updateBattleMessage();
                return;
            }

            sonicMP -= mpCost;
            attackEndFrame = endFrame;
            sonicActionPower = power;
            counterReduction = frame == HOMING_SHOT ? HOMING_SHOT_REDUCTION : 0;
            attackInProgress = true;
            refreshBattleGauges();
            hideBattleOverlay();
            gotoAndPlay(frame);
        }

        private function resolveSonicAction():void {
            if (!attackInProgress || demoEnded || impactLabel != null) return;
            if (currentFrame == HEAL_IMPACT) {
                var healing:int = Math.min(HEAL_AMOUNT, MAX_SONIC_HP - sonicHP);
                sonicHP += healing;
                showImpact("+" + healing, SONIC_IMPACT_TARGET, true);
                return;
            }

            var percent:int = 95 + Math.floor(Math.random() * 11);
            var damage:int = Math.min(mechaHP, Math.floor(sonicActionPower * percent / 100));
            mechaHP -= damage;
            showImpact("-" + damage, MECHA_IMPACT_TARGET);
        }

        private function resolveMechaAttack():void {
            if (!attackInProgress || demoEnded || impactLabel != null) return;
            var damage:int = Math.min(sonicHP, Math.max(0, int(MECHA_DAMAGE[mechaMove]) - counterReduction));
            sonicHP -= damage;
            counterReduction = 0;
            if (sonicHP > 0) planNextMechaMove();
            showImpact("-" + damage, SONIC_IMPACT_TARGET);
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

        private function showImpact(value:String, target:String, healing:Boolean = false):void {
            if (keyboardStage == null) return;

            impactLabel = new Sprite();
            impactLabel.mouseEnabled = false;
            impactLabel.mouseChildren = false;
            impactTarget = target;
            impactStartFrame = currentFrame;
            for (var i:int = 0; i < value.length; i++) {
                var digit:MovieClip = healing ? new Heal_Digit() : new Damage_digit();
                impactLabel.addChild(digit);
                digit.gotoAndStop(IMPACT_GLYPHS.indexOf(value.charAt(i)) + 1);
                digit.x = i * IMPACT_ADVANCE;
            }
            keyboardStage.addChild(impactLabel);
            updateImpact();
            addEventListener(Event.EXIT_FRAME, updateImpact);
        }

        private function updateImpact(event:Event = null):void {
            if (keyboardStage == null || impactLabel == null) return;
            var opacity:Number;
            if (impactHoldStarted < 0) {
                var fadeFrames:Number = Math.min(4, (attackEndFrame - impactStartFrame) / 3);
                opacity = (currentFrame - impactStartFrame) / fadeFrames;
            } else {
                var fadeElapsed:int = getTimer() - impactHoldStarted - IMPACT_HOLD_MS;
                opacity = 1 - fadeElapsed / IMPACT_FADE_MS;
            }
            opacity = Math.max(0, Math.min(1, opacity));
            impactLabel.alpha = opacity * opacity * (3 - 2 * opacity);

            // The camera is stationary during the hold. Reposition only on resize.
            if (impactHoldStarted >= 0 && event != null) return;

            var width:Number = keyboardStage.stageWidth;
            var height:Number = keyboardStage.stageHeight;
            var scale:Number = height / 360;
            impactLabel.scaleX = scale;
            impactLabel.scaleY = scale;
            var labelWidth:Number = (impactLabel.numChildren * IMPACT_ADVANCE + 4) * scale;
            var labelHeight:Number = 37 * scale;
            var centerX:Number = width * (impactTarget == SONIC_IMPACT_TARGET ? 0.76 : 0.28);
            var headY:Number = height * 0.46;
            var character:DisplayObject = findInstance(this, impactTarget);
            if (character != null) {
                var bounds:Rectangle = character.getBounds(keyboardStage);
                if (bounds.width > 0 && bounds.height > 0 &&
                    bounds.intersects(new Rectangle(0, 0, width, height))) {
                    centerX = bounds.x + bounds.width / 2;
                    headY = bounds.top;
                }
            }
            impactLabel.x = Math.max(4, Math.min(width - labelWidth - 4, centerX - labelWidth / 2));
            impactLabel.y = Math.max(4, Math.min(height - labelHeight - 4, headY - labelHeight - 4));
        }

        private function finishAttack():void {
            if (!attackInProgress || demoEnded || currentFrame != attackEndFrame) return;
            stop();
            if (impactLabel == null) {
                addEventListener(Event.ENTER_FRAME, continueBattle);
                return;
            }
            impactHoldStarted = getTimer();
            impactTimeout = setTimeout(continueBattle, IMPACT_HOLD_MS + IMPACT_FADE_MS);
            updateImpact();
        }

        private function continueBattle(event:Event = null):void {
            removeEventListener(Event.ENTER_FRAME, continueBattle);
            hideImpact();
            if (sonicHP == 0 || mechaHP == 0) {
                attackInProgress = false;
                demoEnded = true;
                stopBattleMusic();
                updateBattleMessage();
            } else if (currentFrame == MECHA_ATTACK_END || currentFrame == MECHA_SPECIAL_END) {
                attackInProgress = false;
                gotoAndStop(BATTLE_MENU);
            } else if (mechaMove == 0) {
                attackEndFrame = MECHA_ATTACK_END;
                gotoAndPlay(MECHA_ATTACK);
            } else {
                attackEndFrame = MECHA_SPECIAL_END;
                gotoAndPlay(MECHA_SPECIAL);
            }
        }

        private function hideImpact():void {
            removeEventListener(Event.EXIT_FRAME, updateImpact);
            if (impactTimeout != 0) clearTimeout(impactTimeout);
            impactTimeout = 0;
            impactHoldStarted = -1;
            if (impactLabel != null && impactLabel.parent != null) {
                impactLabel.parent.removeChild(impactLabel);
            }
            impactLabel = null;
        }

        private function onBattleResize(event:Event):void {
            updateBattleMessage();
            updateImpact();
        }

        private function updateBattleMessage(event:Event = null):void {
            if (keyboardStage == null) return;
            if (!demoEnded && (battleNotice == "" ||
                (currentFrame != BATTLE_MENU && currentFrame != POW_MENU))) {
                hideBattleOverlay();
                return;
            }
            if (battleOverlay == null) {
                battleOverlay = new Sprite();
                battleOverlay.mouseEnabled = false;
                battleOverlay.mouseChildren = false;
                battleMessage = new TextField();
                battleMessage.multiline = true;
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
            battleMessage.height = fontSize * (demoEnded ? 2.5 : 1.6);
            battleMessage.y = demoEnded ? (height - battleMessage.height) / 2 : height * 0.875;
            if (demoEnded) {
                var title:String = mechaHP == 0 ? "Победил" : "Проиграл";
                battleMessage.text = title + "\nСпасибо за прохождение демо-версии!";
                var subtitleFormat:TextFormat = new TextFormat();
                subtitleFormat.size = Math.round(fontSize * 0.65);
                battleMessage.setTextFormat(subtitleFormat, title.length + 1, battleMessage.length);
            } else {
                battleMessage.text = battleNotice;
            }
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
            keyboardStage.addEventListener(Event.DEACTIVATE, resetEnter);
            keyboardStage.addEventListener(Event.RESIZE, onBattleResize);
            // Capture catches button/child targets; bubbling also covers Stage itself.
            keyboardStage.addEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress, true);
            keyboardStage.addEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress);
        }

        private function detachKeyboard(event:Event):void {
            removeEventListener(Event.ENTER_FRAME, resumeMenu);
            removeEventListener(Event.ENTER_FRAME, continueBattle);
            hideImpact();
            removeEventListener(Event.EXIT_FRAME, refreshBattleGauges);
            stopBattleMusic();
            menuMusic.stop();
            hideBattleOverlay();
            if (keyboardStage == null) return;
            keyboardStage.removeEventListener(KeyboardEvent.KEY_DOWN, handleKeyDown);
            keyboardStage.removeEventListener(KeyboardEvent.KEY_UP, handleKeyUp);
            keyboardStage.removeEventListener(Event.DEACTIVATE, resetEnter);
            keyboardStage.removeEventListener(Event.RESIZE, onBattleResize);
            keyboardStage.removeEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress, true);
            keyboardStage.removeEventListener(MouseEvent.MOUSE_DOWN, handleMenuPress);
            keyboardStage = null;
            lastMenuPress = null;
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
