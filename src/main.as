package {
    import flash.display.DisplayObject;
    import flash.display.DisplayObjectContainer;
    import flash.display.FrameLabel;
    import flash.display.MovieClip;
    import flash.display.Sprite;
    import flash.display.StageScaleMode;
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
    import flash.utils.getTimer;

    public class main extends MovieClip {
        private static const FRAME_MENU:int = 227;
        private static const FRAME_OPEN_CONFIG:int = 228;
        private static const FRAME_CONFIG:int = 259;
        private static const FRAME_CLOSE_CONFIG:int = 260;
        private static const FRAME_CLOSE_CONFIG_END:int = 292;
        private static const FRAME_INTRO:int = 293;
        private static const FRAME_BATTLE_INTRO:int = 4216;
        private static const FRAME_ATTACK_MENU:int = 4254;
        private static const FRAME_POW_MENU:int = 4255;
        private static const FRAME_MECHA_ATTACK:int = 4257;
        private static const FRAME_SONIC_ATTACK:int = 4256;

        // HUD coordinates from the reference captures, relative to the full stage.
        // A named Animate instance takes precedence when present on the timeline.
        private static const HUD_ROWS:Array = [
            new Rectangle(0.263, 0.266, 0.337, 0.101),
            new Rectangle(0.225, 0.377, 0.338, 0.101),
            new Rectangle(0.211, 0.495, 0.336, 0.100)
        ];

        private static const MAX_SONIC_HP:int = 720;
        private static const MAX_SONIC_MP:int = 175;
        private static const MAX_MECHA_HP:int = 5500;
        private static const HIGH_HP_PATTERN:Array = [0, 1, 0, 2];
        private static const LOW_HP_PATTERN:Array = [1, 2, 0];
        private static const MECHA_DAMAGE:Array = [100, 120, 170];
        private static const HOMING:Object = {label:"Homing Attack", damage:480, cost:0};
        private static const SPIN:Object = {label:"Spin Dash", damage:720, cost:20};
        private static const PHANTOM:Object = {label:"Phantom Rush", damage:1040, cost:35};
        private static const SHOT:Object = {label:"Homing Shot", damage:600, cost:15, shield:60};
        private static const HEAL:Object = {label:"Heal", restore:260, cost:15};

        private var gameScreen:String = "intro";
        private var gameOverlay:Sprite = new Sprite();
        private var choiceLayer:Sprite = new Sprite();
        private var messageLayer:Sprite = new Sprite();
        private var gameChoices:Array = [];
        private var gameSelection:int = -1;
        private var gameHovered:int = -1;
        private var gamePressed:int = -1;
        private var gameKeyboard:Boolean = false;
        private var gameKeys:Object = {};
        private var gameTime:int = 0;
        private var gameCallback:Function;
        private var gameNeedsLayout:Boolean = false;

        private var sonicHP:int = MAX_SONIC_HP;
        private var sonicMP:int = MAX_SONIC_MP;
        private var mechaHP:int = MAX_MECHA_HP;
        private var nextMechaAttack:int = 0;
        private var mechaPatternPosition:int = 0;
        private var mechaSecondPhase:Boolean = false;
        private var currentMove:Object;
        private var sonicHPBar:MovieClip;
        private var mechaHPBar:MovieClip;
        private var keyboardHand:DisplayObject;

        public function main() {
            if (stage != null) {
                gameInitialize();
            } else {
                addEventListener(Event.ADDED_TO_STAGE, gameInitialize);
            }
        }

        private function gameInitialize(e:Event = null):void {
            removeEventListener(Event.ADDED_TO_STAGE, gameInitialize);
            stage.scaleMode = StageScaleMode.SHOW_ALL;
            gameOverlay.mouseEnabled = false;
            choiceLayer.mouseEnabled = false;
            messageLayer.mouseEnabled = false;
            messageLayer.mouseChildren = false;
            gameOverlay.addChild(choiceLayer);
            gameOverlay.addChild(messageLayer);
            stage.addChild(gameOverlay);

            stage.addEventListener(KeyboardEvent.KEY_DOWN, gameKeyDown);
            stage.addEventListener(KeyboardEvent.KEY_UP, gameKeyUp);
            stage.addEventListener(Event.DEACTIVATE, gameReleaseKeys);
            stage.addEventListener(MouseEvent.MOUSE_UP, gameReleaseMouse);
            addEventListener(Event.EXIT_FRAME, gameTick);

            addFrameScript(FRAME_MENU - 1, gameMainMenu);
            addFrameScript(FRAME_CONFIG - 1, gameConfig);
            addFrameScript(FRAME_CLOSE_CONFIG_END - 1, gameConfigEnd);
            addFrameScript(FRAME_BATTLE_INTRO - 1, gameBattleIntro);
            addFrameScript(FRAME_ATTACK_MENU - 1, gameAttackMenu);
            addFrameScript(FRAME_POW_MENU - 1, gamePowMenu);
        }

        private function gameTick(e:Event):void {
            if (gameNeedsLayout) {
                gameNeedsLayout = false;
                gameBuildControls();
            }
            if (gameCallback != null && getTimer() >= gameTime) {
                var callback:Function = gameCallback;
                gameCallback = null;
                callback();
            }
        }

        private function gameAfter(milliseconds:int, callback:Function):void {
            gameTime = getTimer() + milliseconds;
            gameCallback = callback;
        }

        private function gameSetScreen(screen:String):void {
            gameScreen = screen;
            gameCallback = null;
            gameNeedsLayout = true;
            if (keyboardHand != null) keyboardHand.visible = false;
            while (choiceLayer.numChildren > 0) choiceLayer.removeChildAt(0);
            while (messageLayer.numChildren > 0) messageLayer.removeChildAt(0);
            gameChoices = [];
            gameSelection = -1;
            gameHovered = -1;
            gamePressed = -1;
        }

        private function gameMainMenu():void {
            stop();
            gameSetScreen("menu");
        }

        private function gameConfig():void {
            stop();
            gameSetScreen("config");
        }

        private function gameConfigEnd():void {
            stop();
            gameAfter(40, function():void { gotoAndStop(FRAME_MENU); });
        }

        private function gameBattleIntro():void {
            gameSetScreen("battleIntro");
        }

        private function gameAttackMenu():void {
            stop();
            gameSetScreen("attack");
        }

        private function gamePowMenu():void {
            stop();
            gameSetScreen("pow");
        }

        private function gameOpenConfig():void {
            gameSetScreen("transition");
            gotoAndPlay(FRAME_OPEN_CONFIG);
        }

        private function gameCloseConfig():void {
            gameSetScreen("transition");
            gotoAndPlay(FRAME_CLOSE_CONFIG);
        }

        private function gameStart():void {
            sonicHP = MAX_SONIC_HP;
            sonicMP = MAX_SONIC_MP;
            mechaHP = MAX_MECHA_HP;
            mechaSecondPhase = false;
            mechaPatternPosition = 0;
            gamePlanMechaTurn();
            gameSetScreen("intro");
            gotoAndPlay(FRAME_INTRO);
        }

        private function gameBuildControls():void {
            if (gameScreen == "menu") {
                gameChoice("Button_Start", new Rectangle(50, 750, 1400, 184), gameStart,
                    true, "Start_NoCursor", "Start_CursorDetacted");
                gameChoice("Config_Button", new Rectangle(50, 940, 1400, 184), gameOpenConfig,
                    true, "Config_NoCursorDetacted", "Config_CursorDetacted");
            } else if (gameScreen == "config") {
                gameChoice("Exit_Button", new Rectangle(2490, 1970, 1200, 180), gameCloseConfig);
            } else if (gameScreen == "attack") {
                gameChoice("Attack_Button", gameHudRow(0),
                    function():void { gameSonicTurn(HOMING); });
                gameChoice("Pow_Button", gameHudRow(1),
                    function():void { gotoAndStop(FRAME_POW_MENU); });
                gameWarning();
            } else if (gameScreen == "pow") {
                gameMoveChoice("Spin_Dash_Button", SPIN, 0);
                gameMoveChoice("Phantom_Rush_Button", PHANTOM, 1);
                gameMoveChoice("Homing_Shot_Button", SHOT, 2);
                gameWarning();
            }

            if (currentFrame >= FRAME_BATTLE_INTRO) {
                gameBindHUD();
                gameUpdateHUD();
            }

            if (gameChoices.length > 0) {
                gameSelection = gameNavigate(-1, 1);
                gamePaintChoices();
            }
        }

        private function gameHudRow(row:int):Rectangle {
            var bounds:Rectangle = HUD_ROWS[row];
            return new Rectangle(bounds.x * stage.stageWidth, bounds.y * stage.stageHeight,
                bounds.width * stage.stageWidth, bounds.height * stage.stageHeight);
        }

        private function gameMoveChoice(instanceName:String, move:Object, row:int):void {
            gameChoice(instanceName, gameHudRow(row),
                function():void { gameSonicTurn(move); }, sonicMP >= move.cost);
        }

        private function gameFind(container:DisplayObjectContainer, instanceName:String):DisplayObject {
            var direct:DisplayObject = container.getChildByName(instanceName);
            if (direct != null) return direct;
            for (var i:int = 0; i < container.numChildren; i++) {
                var child:DisplayObjectContainer = container.getChildAt(i) as DisplayObjectContainer;
                if (child == null) continue;
                var found:DisplayObject = gameFind(child, instanceName);
                if (found != null) return found;
            }
            return null;
        }

        private function gameChoice(instanceName:String, fallback:Rectangle, action:Function,
                                    enabled:Boolean = true, idle:String = "", over:String = ""):void {
            var art:MovieClip = gameFind(this, instanceName) as MovieClip;
            var target:Sprite = new Sprite();
            var bounds:Rectangle = fallback;
            var battle:Boolean = gameScreen == "attack" || gameScreen == "pow";
            if (art != null) {
                if (!battle) gameMenuArt(art, idle, 1);
                var artBounds:Rectangle = art.getBounds(choiceLayer);
                if (artBounds.width > 1 && artBounds.height > 1) {
                    bounds = artBounds;
                }
            }

            target.name = "choice" + gameChoices.length;
            target.x = bounds.x;
            target.y = bounds.y;
            target.buttonMode = enabled;
            target.mouseChildren = false;
            target.mouseEnabled = enabled;
            target.addEventListener(MouseEvent.ROLL_OVER, gameMouseOver);
            target.addEventListener(MouseEvent.ROLL_OUT, gameMouseOut);
            target.addEventListener(MouseEvent.MOUSE_DOWN, gameMouseDown);
            target.addEventListener(MouseEvent.CLICK, gameMouseClick);
            choiceLayer.addChild(target);

            gameChoices.push({target:target, art:art, bounds:bounds, battle:battle, idle:idle,
                over:over, action:action, enabled:enabled, highlighted:false});
        }

        private function gameMenuArt(art:MovieClip, label:String, fallback:int):void {
            for each (var frameLabel:FrameLabel in art.currentLabels) {
                if (frameLabel.name == label) {
                    art.gotoAndStop(frameLabel.frame);
                    return;
                }
            }
            art.gotoAndStop(Math.min(fallback, art.totalFrames));
        }

        private function gamePaintChoices():void {
            for (var i:int = 0; i < gameChoices.length; i++) {
                var item:Object = gameChoices[i];
                var hovered:Boolean = item.enabled && i == gameHovered;
                var keyboardSelected:Boolean = gameKeyboard && i == gameSelection;
                var pressed:Boolean = i == gamePressed;
                var target:Sprite = item.target;
                target.graphics.clear();

                if (!item.battle && item.art is MovieClip) {
                    var clip:MovieClip = item.art;
                    if (item.highlighted != hovered) {
                        gameMenuArt(clip, hovered ? item.over : item.idle, hovered ? 2 : 1);
                        item.highlighted = hovered;
                    }
                    clip.transform.colorTransform = pressed ?
                        new ColorTransform(1, 0.76, 0.35) : new ColorTransform();
                }

                // Paint only feedback on the existing HUD. Transparent fills remain clickable.
                if (keyboardSelected) target.graphics.lineStyle(5, 0xFADB49, 0.88);
                if (!item.enabled) target.graphics.beginFill(0x050D1A, 0.55);
                else if (item.battle && (hovered || pressed)) {
                    target.graphics.beginFill(0xFADB49, pressed ? 0.22 : 0.11);
                } else {
                    target.graphics.beginFill(0x000000, 0);
                }
                target.graphics.drawRoundRect(0, 0, item.bounds.width, item.bounds.height, 72, 72);
                target.graphics.endFill();
            }
            gamePositionHand();
        }

        private function gamePositionHand():void {
            if (keyboardHand == null) return;
            keyboardHand.visible = gameSelection >= 0 &&
                (gameScreen == "attack" || gameScreen == "pow");
            if (!keyboardHand.visible) return;

            var bounds:Rectangle = gameChoices[gameSelection].bounds;
            var currentBounds:Rectangle = keyboardHand.getBounds(gameOverlay);
            if (currentBounds.width > 0) {
                var scale:Number = stage.stageWidth * 0.072 / currentBounds.width;
                keyboardHand.scaleX *= scale;
                keyboardHand.scaleY *= scale;
            }
            var handBounds:Rectangle = keyboardHand.getBounds(gameOverlay);
            var origin:Point = gameOverlay.globalToLocal(
                keyboardHand.parent.localToGlobal(new Point(keyboardHand.x, keyboardHand.y)));
            // Keep the hand immediately to the left of the selected action.
            var gap:Number = stage.stageWidth * 0.014;
            var position:Point = keyboardHand.parent.globalToLocal(gameOverlay.localToGlobal(
                new Point(origin.x + bounds.left - gap - handBounds.right,
                    origin.y + bounds.top + bounds.height / 2 - (handBounds.top + handBounds.height / 2))));
            keyboardHand.x = position.x;
            keyboardHand.y = position.y;
        }

        private function gameMouseOver(e:MouseEvent):void {
            gameKeyboard = false;
            gameHovered = int(Sprite(e.currentTarget).name.substr(6));
            gameSelection = gameHovered;
            gamePaintChoices();
        }

        private function gameMouseOut(e:MouseEvent):void {
            gameHovered = -1;
            gamePressed = -1;
            gamePaintChoices();
        }

        private function gameMouseDown(e:MouseEvent):void {
            gameKeyboard = false;
            gamePressed = int(Sprite(e.currentTarget).name.substr(6));
            gamePaintChoices();
        }

        private function gameReleaseMouse(e:MouseEvent):void {
            gamePressed = -1;
            gamePaintChoices();
        }

        private function gameMouseClick(e:MouseEvent):void {
            gameActivate(int(Sprite(e.currentTarget).name.substr(6)));
        }

        private function gameActivate(index:int):void {
            if (index < 0 || index >= gameChoices.length || !gameChoices[index].enabled) return;
            if (gameCallback != null) return;
            var action:Function = gameChoices[index].action;
            gamePressed = index;
            gamePaintChoices();
            gameAfter(85, action);
        }

        private function gameKeyDown(e:KeyboardEvent):void {
            var key:uint = e.keyCode;
            if (gameKeys[key]) return;
            gameKeys[key] = true;

            if (key == Keyboard.ENTER && gameScreen == "intro" &&
                currentFrame >= FRAME_INTRO && currentFrame < FRAME_BATTLE_INTRO) {
                gotoAndPlay(FRAME_BATTLE_INTRO);
                return;
            }

            if (gameChoices.length == 0 || gameCallback != null) return;
            if (key == Keyboard.ESCAPE && gameScreen == "config") {
                gameActivate(0);
            } else if (key == Keyboard.ESCAPE && gameScreen == "pow") {
                gotoAndStop(FRAME_ATTACK_MENU);
            } else if (key == Keyboard.ENTER) {
                gameKeyboard = true;
                gameHovered = -1;
                gameActivate(gameSelection);
            } else if (key == Keyboard.UP || key == Keyboard.LEFT ||
                       key == Keyboard.DOWN || key == Keyboard.RIGHT) {
                gameKeyboard = true;
                gameHovered = -1;
                gameSelection = gameNavigate(gameSelection,
                    key == Keyboard.UP || key == Keyboard.LEFT ? -1 : 1);
                gamePaintChoices();
            }
        }

        private function gameKeyUp(e:KeyboardEvent):void {
            delete gameKeys[e.keyCode];
        }

        private function gameReleaseKeys(e:Event):void {
            gameKeys = {};
        }

        private function gameNavigate(from:int, step:int):int {
            var count:int = gameChoices.length;
            for (var i:int = 1; i <= count; i++) {
                var index:int = (from + step * i + count * 2) % count;
                if (gameChoices[index].enabled) return index;
            }
            return -1;
        }

        private function gamePlanMechaTurn():void {
            var belowHalf:Boolean = mechaHP <= MAX_MECHA_HP / 2;
            if (belowHalf && !mechaSecondPhase) {
                mechaSecondPhase = true;
                mechaPatternPosition = 0;
            }
            var pattern:Array = mechaSecondPhase ? LOW_HP_PATTERN : HIGH_HP_PATTERN;
            nextMechaAttack = pattern[mechaPatternPosition % pattern.length];
        }

        private function gameWarning():void {
            if (nextMechaAttack == 0) return;
            gameLabel(messageLayer, "Меха-Соник готовит спецатаку  № " + nextMechaAttack,
                790, 1410, 2260, 58, 0xFADB49);
        }

        private function gameSonicTurn(move:Object):void {
            if (sonicMP < move.cost) return;
            currentMove = move;
            sonicMP -= move.cost;
            gameSetScreen("sonicTurn");
            gotoAndStop(FRAME_SONIC_ATTACK);
            gameUpdateHUD();
            gameNotice(move.label, 0xFADB49);
            gameAfter(3300, gameSonicImpact);
        }

        private function gameSonicImpact():void {
            if (currentMove.restore) {
                var recovered:int = Math.min(currentMove.restore, MAX_SONIC_HP - sonicHP);
                sonicHP += recovered;
                gamePopup("+" + recovered, sonicHPBar, 2900, 0x70FF89);
            } else {
                var damage:int = gameSonicDamage(currentMove.damage, Math.random());
                var applied:int = Math.min(mechaHP, damage);
                mechaHP -= applied;
                gamePopup("-" + applied, mechaHPBar, 380, 0xFADB49);
            }
            gameUpdateHUD();
            gameAfter(1200, gameAfterSonic);
        }

        private function gameSonicDamage(base:int, roll:Number):int {
            var percent:int = 95 + Math.min(10, Math.floor(roll * 11));
            return Math.floor(base * percent / 100);
        }

        private function gameAfterSonic():void {
            if (mechaHP == 0) {
                gameEnd(true);
                return;
            }
            gameSetScreen("mechaTurn");
            gotoAndStop(FRAME_MECHA_ATTACK);
            gameNotice(nextMechaAttack == 0 ? "Меха-Соник атакует" :
                "Меха-Соник: спецатака № " + nextMechaAttack, 0xFFAC69);
            gameAfter(2800, gameMechaImpact);
        }

        private function gameMechaImpact():void {
            var damage:int = gameMechaDamage(nextMechaAttack, currentMove.shield ?
                int(currentMove.shield) : 0);
            var applied:int = Math.min(sonicHP, damage);
            sonicHP -= applied;
            gameUpdateHUD();
            gamePopup("-" + applied, sonicHPBar, 2900, 0xFFAC69);
            gameAfter(1200, gameAfterMecha);
        }

        private function gameMechaDamage(attack:int, reduction:int):int {
            return Math.max(0, int(MECHA_DAMAGE[attack]) - reduction);
        }

        private function gameAfterMecha():void {
            if (sonicHP == 0) {
                gameEnd(false);
                return;
            }
            mechaPatternPosition++;
            gamePlanMechaTurn();
            gotoAndStop(FRAME_ATTACK_MENU);
        }

        private function gameEnd(won:Boolean):void {
            stop();
            gameSetScreen("result");
            messageLayer.graphics.beginFill(0x080D11, 0.9);
            messageLayer.graphics.drawRoundRect(950, 788, 1940, 500, 36, 36);
            messageLayer.graphics.endFill();
            gameLabel(messageLayer, won ? "Победа" : "Поражение", 950, 867, 1940,
                146, won ? 0xFADB49 : 0xFFAC69);
            gameLabel(messageLayer, "Конец демоверсии", 950, 1070, 1940, 65, 0xFFFFFF);
        }

        private function gameBindHUD():void {
            sonicHPBar = gameFind(this, "Sonic_HPBAR") as MovieClip;
            mechaHPBar = gameFind(this, "Mecha_BAR") as MovieClip;
            keyboardHand = gameFind(this, "CusorForKeyBoard");
            if (keyboardHand != null) keyboardHand.visible = false;
        }

        private function gameUpdateHUD():void {
            gameFill(sonicHPBar, "hpFill", sonicHP / MAX_SONIC_HP);
            gameFill(sonicHPBar, "mpFill", sonicMP / MAX_SONIC_MP);
            gameFill(mechaHPBar, "hpFill", mechaHP / MAX_MECHA_HP);
        }

        private function gameFill(bar:MovieClip, fillName:String, fraction:Number):void {
            if (bar == null) return;
            var fill:DisplayObject = bar.getChildByName(fillName);
            if (fill != null) {
                // Keep the edge nearest the portrait fixed, including on Sonic's mirrored HUD.
                var scale:Number = Math.max(0, Math.min(1, fraction));
                var anchor:Number = fill.getBounds(fill).left;
                fill.visible = scale > 0;
                fill.scaleX = scale > 0 ? scale : 1;
                fill.x = anchor * (1 - scale);
            }
        }

        private function gamePopup(text:String, bar:MovieClip, fallbackX:Number, color:uint):void {
            var x:Number = fallbackX;
            if (bar != null) {
                var bounds:Rectangle = bar.getBounds(gameOverlay);
                x = bounds.x + (bounds.width - 540) / 2;
            }
            gameLabel(messageLayer, text, x, 275, 540, 102, color);
        }

        private function gameNotice(text:String, color:uint):void {
            gameLabel(messageLayer, text, 800, 1500, 2240, 72, color);
        }

        private function gameLabel(parent:Sprite, text:String, x:Number, y:Number, width:Number,
                           size:int, color:uint):TextField {
            var field:TextField = new TextField();
            field.defaultTextFormat = new TextFormat("_sans", size, color, true, null, null,
                null, null, TextFormatAlign.CENTER);
            field.mouseEnabled = false;
            field.selectable = false;
            field.x = x;
            field.y = y;
            field.width = width;
            field.height = size * 1.65;
            field.text = text;
            parent.addChild(field);
            return field;
        }
    }
}
