import backend.Controls;
import backend.Discord;
import flixel.sound.FlxSound;
import flixel.addons.transition.FlxTransitionableState;
import flixel.text.FlxText;
import states.AlisonDialogueSubState;
import Main;

var underlay:FlxSprite;
var main:FlxSprite;

var painting:FlxSprite;
var paintingHitbox:FlxSprite;

var art:FlxSprite;
var artHitbox:FlxSprite;

var music:FlxSprite;
var musicHitbox:FlxSprite;

var maigo:FlxSprite;
var maigoHitbox:FlxSprite;
var maigoIntroduction:Bool = false;
var dialogueActive:Bool = false;

var back:FlxSprite;
var customCursor:FlxSprite;

var allowInput:Bool = true;
var allowMouse:Bool = true;
var galleryPhase:Int = 0;
var overlaps:Bool = false;
var debug:Bool = false;

var maigoDialogues:Array<String> = [];

function onCreate()
{
    Paths.clearStoredMemory();

    FlxTransitionableState.skipNextTransIn = true;
    FlxTransitionableState.skipNextTransOut = true;

    FlxG.mouse.useSystemCursor = false;
    FlxG.mouse.visible = false;

    if (DiscordClient != null) DiscordClient.changePresence("Gallery", null);

    if (!GalleryState.dataSelect) {
        FlxG.camera.alpha = 0;
        new FlxTimer().start(0.001, function(tmr) {
            FlxG.camera.alpha = 1;
            FlxG.camera.flash(0xFF000000, 0.6);
        });
    }

    underlay = new FlxSprite(0, 0).makeGraphic(1, 1, 0xFF393C10);
    underlay.scale.set(1000, 1000);
    underlay.screenCenter();
    game.add(underlay);

    maigoDialogues = FlxG.save.data.seenMaigoDialogues;

    main = new FlxSprite(0, 0);
    main.frames = Paths.getSparrowAtlas("menus/gallery/room");
    main.animation.addByPrefix("main", "room", 15, true);
    main.animation.addByPrefix("monitorZoom", "monitorZoom", 15, false);
    main.animation.addByPrefix("discmanZoom", "discmanZoom", 15, false);
    main.animation.addByPrefix("paintingZoom", "paintingZoom", 15, false);
    main.animation.play("main", true);
    main.scale.set(3.5, 3.5);
    main.screenCenter();
    game.add(main);

    painting = new FlxSprite(607.5, 261.5).loadGraphic(Paths.image("menus/gallery/painting"));
    painting.scale.set(3.5, 3.5);
    game.add(painting);

    paintingHitbox = new FlxSprite(550, 225).makeGraphic(160, 115, 0xFFFFFFFF);
    paintingHitbox.alpha = 0.001;
    paintingHitbox.angle = -5;
    game.add(paintingHitbox);

    art = new FlxSprite(448.5, 387.9);
    art.frames = Paths.getSparrowAtlas("menus/gallery/monitor");
    art.animation.addByPrefix("main", "monitor", 15, false);
    art.animation.addByPrefix("static", "staticMonitor", 15, true);
    art.animation.play("main");
    art.scale.set(3.5, 3.5);
    game.add(art);

    artHitbox = new FlxSprite(418, 353).makeGraphic(88, 98, 0xFFFFFFFF);
    artHitbox.alpha = 0;
    game.add(artHitbox);

    music = new FlxSprite(561.5, 435.9).loadGraphic(Paths.image("menus/gallery/discman"));
    music.scale.set(3.5, 3.5);
    game.add(music);

    musicHitbox = new FlxSprite(527, 419).makeGraphic(105, 45, 0xFFFFFFFF);
    musicHitbox.alpha = 0;
    game.add(musicHitbox);

    maigo = new FlxSprite(310, 275);
    maigo.frames = Paths.getSparrowAtlas("menus/gallery/maigo/gallery");
    maigo.animation.addByPrefix("idleA", "idleA", 15, true);
    maigo.animation.addByPrefix("idleB", "idleB", 15, true);
    maigo.animation.addByPrefix("idleC", "idleC", 15, true);
    var maigoIdles = ["idleA", "idleB", "idleC"];
    maigo.animation.play(maigoIdles[FlxG.random.int(0, maigoIdles.length - 1)]);
    maigo.scale.set(3, 3);
    game.add(maigo);

    maigoHitbox = new FlxSprite(10, 275).makeGraphic(10, 10, 0xFFFFFFFF);
    maigoHitbox.alpha = 0;
    game.add(maigoHitbox);

    switch (maigo.animation.curAnim.name)
    {
        case "idleA":
            maigoHitbox.setPosition(126, 125);
            maigoHitbox.scale.set(17, 50);

        case "idleB":
            maigoHitbox.setPosition(145, 120);
            maigoHitbox.scale.set(15, 51);

        case "idleC":
            maigoHitbox.setPosition(106, 125);
            maigoHitbox.scale.set(21, 50);
    }

    maigoHitbox.updateHitbox();

    Paths.clearUnusedMemory();
    GalleryState.dataSelect = false;

    back = new FlxSprite(10, 635).loadGraphic(Paths.image("menus/options/back"));
    back.scale.set(3, 3);
    back.updateHitbox();
    back.alpha = 0.001;
    game.add(back);

    customCursor = new FlxSprite(-100, -100); // this really sucks
    customCursor.frames = Paths.getSparrowAtlas("cursor");
    customCursor.animation.addByPrefix("default", "default", 24, false);
    customCursor.animation.addByPrefix("wait", "wait", 24, false);
    customCursor.animation.addByPrefix("hover", "hover", 24, false);
    customCursor.animation.play("default");
    customCursor.scale.set(1.5, 1.5);
    game.add(customCursor);

    if (!FlxG.save.data.seenMaigoIntroduction || debug) {
        allowInput = false;
        customCursor.animation.play("default", true);
        maigo.alpha = 0.001;
        maigoIntroduction = true;

        new FlxTimer().start(0.5, function(tmr) {
            startAlisonIntroduction();
        });
    } else {
        back.alpha = 1;
        playMusic();
    }
}

function playMusic()
{
    if (FlxG.sound.music == null) FlxG.sound.playMusic(Paths.music("meet-maigo"), 1);
    if (!FlxG.sound.music.playing) FlxG.sound.music.resume();
    FlxG.sound.music.play();
    FlxG.sound.music.volume = 1;
}

function startAlisonIntroduction()
{
    allowInput = false;
    customCursor.animation.play("default", true);

    maigo.alpha = 0.001;
    maigoIntroduction = true;
    startAlisonDialogue(function(completed:Bool) {
        allowInput = true;
        maigo.alpha = 1;
        maigoIntroduction = false;
        playMusic();
        back.alpha = 1;
        if (completed) {
            FlxG.save.data.seenMaigoIntroduction = true;
            FlxG.save.flush();
        }
    });
}

function startAlisonDialogue(onEnd:Bool->Void)
{
    dialogueActive = true;
    FlxG.state.openSubState(new AlisonDialogueSubState("alison_intro", null, null, function(completed:Bool) {
        dialogueActive = false;
        if (onEnd != null)
            onEnd(completed);
    }));
}

function onUpdate(e)
{
    customCursor.x = FlxG.mouse.x;
    customCursor.y = FlxG.mouse.y;

    var overlaps = (FlxG.mouse.overlaps(artHitbox) && galleryPhase == 0 || 
    FlxG.mouse.overlaps(musicHitbox) && galleryPhase == 0 ||
    FlxG.mouse.overlaps(paintingHitbox) && galleryPhase == 0 ||
    FlxG.mouse.overlaps(maigoHitbox) && galleryPhase == 0 ||
    FlxG.mouse.overlaps(back) && back.alpha == 1);

    if (dialogueActive) {
        customCursor.animation.play("default", true);
        return;
    }

    if (allowInput && overlaps) {
        customCursor.animation.play("hover", true);
    } else if (allowInput && !overlaps) {
        customCursor.animation.play("default", true);
    } else if (!allowInput && !maigoIntroduction) {
        customCursor.animation.play("wait", true);
    }

    if (allowInput) {
        switch (galleryPhase) {
            case 0:
                if (FlxG.mouse.justPressed && allowMouse) {
                    if (FlxG.mouse.overlaps(paintingHitbox)) {
                        allowInput = false;
                        for (i in [painting, music, art, maigo, back]) i.alpha = 0.001;
                        main.animation.play("paintingZoom", true);
                        main.animation.finishCallback = function (wow)
                        {
                            galleryPhase = 1;
                            main.animation.finishCallback = null;
                            allowInput = true;
                            customCursor.animation.play("default", true);

                            var seenDialogue:Bool = false;

                            for (i in maigoDialogues) {
                                if (i == "maigoArtwork") {
                                    seenDialogue = true;
                                    break;
                                }
                            }
                            if (!seenDialogue) {
                                allowInput = false;
                                new FlxTimer().start(0.7, function(tmr) {
                                    FlxTween.tween(FlxG.sound.music, {volume: 0.3}, 0.2);
                                    startAlisonDialogue(function(completed:Bool) {
                                        allowInput = true;
                                        back.alpha = 1;
                                        FlxTween.tween(FlxG.sound.music, {volume: 1}, 0.2);
                                        if (completed)
                                            maigoDialogues.push("maigoArtwork");
                                    });
                                });
                            } else {
                                back.alpha = 1;
                            }
                        }
                    } else if (FlxG.mouse.overlaps(musicHitbox)) {
                        allowInput = false;
                        for (i in [painting, music, art, maigo, back]) i.alpha = 0.001;
                        main.animation.play("discmanZoom", true);
                        main.animation.finishCallback = function (wow)
                        {
                            main.animation.finishCallback = null;
                            Paths.clearUnusedMemory();
                            saveSeenDialogues();
                            MusicBeatState.switchState(new MusicPlayerState());
                        }
                    } else if (FlxG.mouse.overlaps(artHitbox)) {
                        allowInput = false;
                        for (i in [painting, music, art, maigo, back]) i.alpha = 0.001;
                        underlay.color = 0xFF0F070F;
                        main.animation.play("monitorZoom", true);
                        main.animation.finishCallback = function (wow)
                        {
                            main.animation.finishCallback = null;
                            Paths.clearUnusedMemory();
                            saveSeenDialogues();
                            MusicBeatState.switchState(new ComputerState());
                        }
                    } else if (FlxG.mouse.overlaps(maigoHitbox)) {
                        maigo.alpha = 0.001;
                        back.alpha = 0.001;
                        allowInput = false;
                        FlxTween.tween(FlxG.sound.music, {volume: 0.3}, 0.2);
                        startAlisonDialogue(function(_completed:Bool) {
                            allowInput = true;
                            back.alpha = 1;
                            maigo.alpha = 1;
                            FlxTween.tween(FlxG.sound.music, {volume: 1}, 0.2);
                        });
                    }
                }
        }

        if (controls.BACK || FlxG.mouse.justPressed && FlxG.mouse.overlaps(back)) leaveGallery();
    }
}

function leaveGallery()
{
    switch (galleryPhase)
    {
        case 0:
            allowInput = false;
            allowMouse = false;
            galleryPhase = -1;
            for (i in [main, painting, music, art, customCursor, maigo, back]) FlxTween.color(i, 0.4, 0xFFFFFFFF, 0xFF0000FF);
            FlxTween.tween(FlxG.sound.music, {volume: 0}, 0.5);
            FlxG.camera.fade(0xFF000000, 0.7, false, null, true);
            new FlxTimer().start(0.75, function(tmr) {
                FlxG.sound.music.stop();
                FlxG.sound.music = null;
                saveSeenDialogues();
                MusicBeatState.switchState(new MainMenuState());
            });

        case 1:
            allowInput = false;
            back.alpha = 0.001;
            main.animation.play("paintingZoom", true, true);
            main.animation.finishCallback = function (wow)
            {
                back.alpha = 1;
                galleryPhase = 0;
                main.animation.play("main", true);
                main.animation.finishCallback = null;
                allowInput = true;
                var maigoIdles = ["idleA", "idleB", "idleC"];
                maigo.animation.play(maigoIdles[FlxG.random.int(0, maigoIdles.length - 1)]);
                for (i in [painting, music, art, maigo]) i.alpha = 1;
            }
    }
}

function onDestroy() {}

function saveSeenDialogues()
{
    for (i in maigoDialogues) {
        if (FlxG.save.data.seenMaigoDialogues.contains(i)) continue;
        FlxG.save.data.seenMaigoDialogues.push(i);
    }

    FlxG.save.flush();
}