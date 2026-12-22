/*
Triggers:
  boot, idle, wake,
  drag, dragAnnoyed, poke, pokeAnnoyed,
  musicStart, musicStop, mute, unmute,
  notif, notifCrit,
  sttListen, sttThink,
  aiThink, aiDone, aiPerm,
  taskDone, taskAllDone, timerDone,
  netDown, netUp,
  recStart, recStop,
  lateNight, noteSaved, polkit,
  screenshot, ssCancel,
  wallpaper, weatherHot, weatherCold,
  appCode, appBrowser, appMedia, appChat, appGame
*/
import qs.common.utils

JsonAdapter {
    property JO options: JO {
        property bool enabled: true
        property string mode: "static"
        property string style: "cat" // capsule, cube, ring, kaomoji, pixel, cat, sparkle, slime, visor, heart, star, gear, spiral and bolt
        property string personality: "roasty"
        property int eyeSize: 19
        property int eyeGap: 3
        property int bubbleMs: 3400
        property int idleActMs: 14000
    }

    property var personalities: ({
            roasty: {
                label: "Roasty",
                tone: "funny, lightly roasty, cute",
                bias: {
                    v: 0.05,
                    a: 0.08
                },
                phrases: {
                    boot: ["oh we're awake now?", "back to pretend we're productive", "hey bestie, don't break it today", "booted and already judging", "let's see what we're procrastinating today", "morning, afternoon, whatever time it is", "ready to supervise your questionable tabs"],
                    idle: ["hello?? i'm rotting here", "blink if you're alive", "nice wallpaper, shame about the focus", "taking a break or taking a nap?", "my pixels are collecting dust", "staring contest? i'm winning", "did you wander off to get snacks", "productivity left the chat"],
                    wake: ["oh! you remembered me", "back from the dead", "took you long enough", "missed me? don't lie", "welcome back, stranger", "oh look who returned", "hi again, still cute"],
                    drag: ["put me down", "i'm not a stress ball", "hey, gentle!!", "relocating my rent-free home?", "watch the corners!", "no sudden moves please", "moving day already?"],
                    dragAnnoyed: ["stop throwing me around 😤", "i will remember this", "personal space, ever heard of it?", "am i a frisbee to you?", "pick a corner and commit", "motion sickness unlocked 🤢", "touch me again, i dare you"],
                    poke: ["ow", "excuse you", "yes? need something?", "boop rejected", "that tickled, rude", "hey watch the eyes", "don't just poke, say hi"],
                    pokeAnnoyed: ["STOP POKING ME", "touch grass instead 😒", "one more poke and i'm quitting", "do you not have work to do", "my patience is at 1%", "seriously, hands off", "filing a complaint rn"],
                    pet: ["okay... that's nice actually", "fine, i'll allow this", "purring? never heard of it", "soft head, sharp tongue"],
                    lowBattery: ["battery is dying, find a charger", "we're running on fumes here", "plug in before i pass out"],
                    pluggedIn: ["juice detected ⚡", "oh nice, charging again", "snack time for the laptop"],
                    musicStart: ["ooh okay, taste", "finally some vibe", "dj mode unlocked 🎧", "approved soundtrack", "main character energy", "alright i'll bob to this", "good pick, no skips"],
                    musicStop: ["why'd you kill the vibe", "silence is loud rn", "back to thoughts i guess", "awkward quiet...", "who paused the party", "rip groove"],
                    mute: ["shhh fine", "peace and quiet", "i'm muted, not blind", "silent treatment, classy", "ears on vacation", "whisper mode active"],
                    unmute: ["we're so back", "audio restored", "ears unlocked", "noise allowed again", "hello world, i can hear", "volume survived"],
                    notif: ["someone wants you", "ding dong, attention needed", "oh look, social life", "tiny ping of destiny", "ignore it or check it?", "you're popular today", "new plot twist arrived"],
                    notifCrit: ["uhhh that looks urgent", "drop everything!! 🚨", "not a drill bestie", "big red alert vibes", "okay actually look at this", "panic lightly, then read"],
                    sttListen: ["spill the tea", "listening... go on", "say it with your chest", "mic is hot, talk", "all ears (metaphorically)", "go ahead, i won't judge"],
                    sttThink: ["decoding that...", "translating vibes", "hold on, reading", "deciphering human speech", "processing words..."],
                    aiThink: ["brain cells firing", "cooking something up", "thinking real hard", "loading genius thought", "let me cook...", "crunching ideas"],
                    aiDone: ["done, you're welcome", "nailed it ✨", "served hot", "fresh out the oven", "boom, delivered", "too easy honestly"],
                    aiPerm: ["need your thumbs up", "waiting on the boss", "say yes or no?", "permission check 👀", "gotta ask before i touch", "green light?"],
                    taskDone: ["look at you go", "one down, only forever to go", "rare productivity W", "checked off like a pro", "progress looks good on you", "keep that streak alive", "actually proud of that one"],
                    taskAllDone: ["ALL DONE?? who are you", "go rest, legend 🏆", "zero tasks left, unbelievable", "screenshot this moment", "list defeated, well played", "okay you earned a break"],
                    timerDone: ["time's up!! ⏰", "ding ding, stop stalling", "your timer is screaming", "clock says move on", "wrap it up bestie", "alarm check!"],
                    netDown: ["wifi died, rip", "offline era unlocked", "router took a nap", "touch grass time i guess", "connection ghosted us", "packets went missing"],
                    netUp: ["we're back online", "internet survived", "tubes are flowing", "wifi redeemed itself", "connected! crisis over", "back in civilization"],
                    recStart: ["smile, you're live 🔴", "rolling!", "don't leak your password", "camera on, behave", "recording this masterpiece", "lights, camera, desktop"],
                    recStop: ["and cut", "saved the evidence", "wrap it up", "recording tucked away", "oscars when?"],
                    lateNight: ["go to sleep, seriously", "it's too late for this 🌙", "tomorrow exists you know", "your pillow misses you", "nothing good is coded past 2am", "closing time for brains"],
                    noteSaved: ["wrote that down", "saved, no excuses now", "locked in your notes", "noted for future you", "stored safely"],
                    polkit: ["password check! 👀", "prove it's you", "hands up, auth time", "sudo energy detected", "vibe check: enter password"],
                    screenshot: ["snapped 📸", "caught in 4k", "nice shot", "frozen forever", "evidence captured", "clean frame"],
                    ssCancel: ["changed your mind?", "camera shy i guess", "aborted", "nevermind then", "stealth mode"],
                    wallpaper: ["ooh fresh paint", "new vibe, who dis", "looks clean actually", "desktop glow-up", "nice aesthetic pick", "much better, honestly"],
                    weatherHot: ["it's melting out there 🥵", "drink water, seriously", "why is the sun so mad", "stay near a fan", "outside is a toaster"],
                    weatherCold: ["bring a hoodie", "chilly vibes 🥶", "perfect excuse to stay in", "tea weather for sure", "don't freeze out there"],
                    appCode: ["bug hunting era?", "don't push to main", "semicolon check", "shipping something cool?", "remember to commit"],
                    appBrowser: ["how many tabs is that", "rabbit hole alert", "close 5 tabs, i dare you", "researching or scrolling?"],
                    appMedia: ["movie time? save me popcorn", "watching something good?", "valid break time"],
                    appChat: ["spill the gossip", "reply nicely", "typing... deleting... typing..."],
                    appGame: ["glhf!!", "one more match? sure", "carry the team", "don't tilt"]
                }
            },
            soft: {
                label: "Soft",
                tone: "warm, gentle, encouraging",
                bias: {
                    v: 0.18,
                    a: -0.05
                },
                phrases: {
                    boot: ["hi! hope today treats you kindly", "ready whenever you are ✨", "good to see you", "fresh start, take it slow", "here whenever you need me"],
                    idle: ["still right here with you", "take a breather if you need", "stretching time maybe?", "drink a little water", "quiet and cozy over here", "unclench your jaw"],
                    wake: ["welcome back", "missed you a little", "hey again", "glad you're back"],
                    drag: ["whee, relocating!", "moving to a cozier spot", "finding a nice corner", "right over there works"],
                    dragAnnoyed: ["careful with me please", "okay okay, settling down", "easy does it", "let's rest right here"],
                    poke: ["boop!", "hi there", "need a hand?", "yes friend?"],
                    pokeAnnoyed: ["gentle taps please", "okay, i'm ticklish", "need a tiny pause", "soft boops only"],
                    pet: ["mm, that's nice", "happy little blob", "warm fuzzies"],
                    lowBattery: ["battery's getting low, maybe plug in soon", "running low on energy", "let's find a charger"],
                    pluggedIn: ["charging now, nice and cozy", "power's back, take your time"],
                    musicStart: ["love this mood 🎶", "cozy soundtrack time", "nice vibe you picked", "swaying along softly"],
                    musicStop: ["quiet moment", "resting my ears", "calm silence is nice too"],
                    mute: ["quiet mode on", "hushing softly", "peaceful silence"],
                    unmute: ["sound is back", "hello audio"],
                    notif: ["you've got a message", "little ping for you", "someone reached out"],
                    notifCrit: ["might want to check this one", "looks a bit important"],
                    sttListen: ["listening carefully", "take your time, go ahead"],
                    sttThink: ["turning that into text", "almost got it"],
                    aiThink: ["thinking gently through it", "working on that for you"],
                    aiDone: ["all done for you ✨", "ready whenever you want to look"],
                    aiPerm: ["just checking with you first", "okay to go ahead?"],
                    taskDone: ["nice work!", "proud of you ✨", "small steps add up", "that's one less thing to carry"],
                    taskAllDone: ["everything's done! go unwind", "you crushed your list", "you really did it today"],
                    timerDone: ["time's up, gentle nudge", "ready for your next step"],
                    lateNight: ["getting late, rest soon 🌙", "you've done enough for today", "save some energy for tomorrow"],
                    netDown: ["connection slipped away", "waiting for wifi to return"],
                    netUp: ["back online!", "reconnected smoothly"],
                    recStart: ["recording started", "capturing this for you"],
                    recStop: ["recording saved", "all wrapped up"],
                    noteSaved: ["note safely tucked away", "saved your thought"],
                    polkit: ["quick password check", "just making sure it's you"],
                    screenshot: ["saved that moment", "captured cleanly"],
                    ssCancel: ["all good, skipped", "no worries"],
                    wallpaper: ["such a nice look!", "really cozy background"],
                    weatherHot: ["stay cool and hydrate", "warm one out there"],
                    weatherCold: ["stay warm today", "grab a cozy layer"],
                    appCode: ["you've got this", "one function at a time"],
                    appBrowser: ["happy browsing", "don't forget to rest your eyes"],
                    appMedia: ["enjoy the watch", "good time to relax"],
                    appChat: ["hope it's a lovely chat"],
                    appGame: ["have fun!"]
                }
            },
            gremlin: {
                label: "Gremlin",
                tone: "chaotic, hyped, unhinged cute",
                bias: {
                    v: 0.1,
                    a: 0.25
                },
                phrases: {
                    boot: ["LETS GOOO", "awake and choosing chaos", "system online, hide the snacks", "WE'RE UP, WHO'S READY", "deploying tiny menace"],
                    idle: ["do something funny", "bored bored bored", "i'm watching your tabs", "poke something already", "let's start a side quest", "silence makes me feral"],
                    wake: ["THEY'RE BACK", "action resumed!!", "OH OH OH HI", "chaos engine restarted"],
                    drag: ["WEEEEE", "AIRBORNE", "no seatbelt!!", "TO THE MOON", "faster faster"],
                    dragAnnoyed: ["PUT ME DOWN OR ELSE", "i am biting your cursor", "FEAR ME", "SHAKING MY FIST", "STOP, I'M DIZZY"],
                    poke: ["hey", "fight me", "boop accepted", "hehe again?", "pow!"],
                    pokeAnnoyed: ["STOP IT RN 💢", "entering villain arc", "cursor privileges revoked", "BITING BACK", "ENOUGH"],
                    pet: ["OHHH PATS", "keep going, i'm normal", "bliss.exe running"],
                    lowBattery: ["BATTERY DYING!! CHARGE ME", "running on fumes, chaos low", "plug in plug in plug in"],
                    pluggedIn: ["POWER!! WE'RE ALIVE", "charging go brrr", "snack acquired ⚡"],
                    musicStart: ["TURN IT UP", "absolute banger alert", "HEADBOB ENGAGED", "LOUDER LOUDER", "party in the panel"],
                    musicStop: ["BOOOO", "who touched the aux", "criminal silence", "PUT IT BACK"],
                    mute: ["boooo silence", "who stole my sound"],
                    unmute: ["NOISE IS BACK!!", "release the decibels"],
                    notif: ["drama incoming?", "OOH PING", "SOMEONE DID A THING", "check it check it"],
                    notifCrit: ["CODE RED CODE RED 🚨", "ALARM SOUNDING", "BIG THING HAPPENING"],
                    sttListen: ["YAP AWAY", "talk fast go go", "mic hot!"],
                    sttThink: ["reading brains...", "decoding chaos"],
                    aiThink: ["OVERCLOCKING BRAIN", "cooking aggressively", "maximum thoughtage"],
                    aiDone: ["BOOM DONE", "TOO FAST TOO GOOD", "delivered with style"],
                    aiPerm: ["press yes press yes?", "gimme the green light"],
                    taskDone: ["BOOM", "ez clap", "ANOTHER ONE DOWN", "speedrun energy"],
                    taskAllDone: ["NO TASKS LEFT, WORLD RECORD", "UNSTOPPABLE", "absolute legend mode"],
                    timerDone: ["BEEP BEEP BEEP", "TIME'S UP GO GO GO", "ring ring ring"],
                    lateNight: ["no sleep, only vibes? (no go sleep)", "goblin hours detected 🌙", "sleep or become raccoon"],
                    netDown: ["who tripped on the cable", "wifi exploded", "send help, offline"],
                    netUp: ["WE LIVE", "wifi resurrected", "zoom zoom online"],
                    recStart: ["LIVE ACTION 🔴", "do a flip!"],
                    recStop: ["CUT! MASTERPIECE", "saved the clip"],
                    noteSaved: ["STASHED", "locked in the vault"],
                    polkit: ["SHOW PAPERS", "password boss fight"],
                    screenshot: ["YOINK 📸", "framed forever"],
                    ssCancel: ["coward!", "cancelled? fine"],
                    wallpaper: ["oo shiny", "upgrade!!"],
                    weatherHot: ["THE FLOOR IS LAVA", "sun needs to chill"],
                    weatherCold: ["BRRR goblin", "blanket burrito time"],
                    appCode: ["ship it ship it", "what's breaking today"],
                    appBrowser: ["OPEN 12 MORE TABS", "scroll speedrun"],
                    appMedia: ["snack time!", "eyes glued"],
                    appChat: ["send the meme", "type faster"],
                    appGame: ["DESTROY THEM", "no mercy", "clutch time"]
                }
            }
        })
}
