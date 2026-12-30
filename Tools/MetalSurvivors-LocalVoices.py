"""Offline Pocket TTS for Metal Survivors. No downloads or API keys."""
from pathlib import Path
import argparse,os,sys,shutil,subprocess,tempfile,hashlib,importlib.util
catalog={'axel': ['If somebody goes down, pick ’em up. Then go absolutely feral.', 'I said open the pit. Who opened a second pit inside it?', 'Big lad. Bet he needs a hand getting back up.', 'Who taught the pit to move in formation?', 'Don’t look down. I lost a boot in there.', 'That’s a stage dive, Mal. He’ll be back.', 'For her? Always.'], 'lucias': ['Quiet. I want to hear the frost break on the first chord.', 'I have spent nine winters perfecting this miserable expression.', 'I’ve buried warmer welcomes.', 'You put a tiny scarf on my candle.', 'I can hear you smiling.', 'I heard her too. Keep playing.'], 'brutus': ['Entry’s free. Return your empties. That’s our petrol money.', 'I need a receipt for the barrel. Don’t ask why it’s screaming.', 'You’re barred. And I want my stool back.', 'You can hear my teeth chattering. Different thing.', 'You can’t claim a keg as a dependent.', 'Last orders!', 'You’re welcome. It swivels.', 'Tell it the next round’s on me.', 'I’ve got the receipts. Do you want them by city?'], 'aiden': ['Back row, put your hands up. Good. Now I can find north.', 'The spear? Mic stand. The pointy bit was a management decision.', 'On my mark. Back row leads this one.', 'It looked cold. Don’t tell the others.', 'Your compass keeps pointing at my amp.', 'Did you move my north star?'], 'doug': ['There’s a queue under the floor. Half of them are on the list.', 'Someone’s knocking in seven. That’ll be the old drummer.', 'You’re early. I haven’t dug anything.', 'The dead want a word about your rates.', 'There’s a ghost in the monitor.', 'I’m wearing mine. The date’s wrong.'], 'jesse': ['One pick for the strings. One for the lock on the green room.', 'I’ve got a clean edge and a very dirty signal.', 'Hold still. Your fringe is uneven.', 'Left one? It’s doing better than we are.', 'If I lend you this pick, what comes back?', 'I can split a hair at twenty paces.', 'Put it back. That was the solo.', 'Fine. But you’re labelling the grave this time.'], 'malcolm': ['Starboard stack’s leaking. If it sinks, we’re acoustic.', 'Which one of you put a landlocked city on my sailing chart?', 'All hands on deck. Yes, even the loose ones.', 'The fog’s too thick. I need a lighthouse.', 'Man overboard!', 'At this point? Mostly the drummer’s bank.'], 'xavier': ['I’ll play the low part. Leave the high part open for her.', 'Two leads on the desk, please. Don’t unplug the other one.', 'She always took the solo here. Give me a bar.', 'Tell him to sing closer to the mic.', 'Can you leave two beats empty after the bridge?', 'I thought I heard her in the crowd.'], 'stryker': ['Ground’s good. Cables are good. Roof’s somebody else’s problem.', 'Technically it’s a tank. For tax purposes it’s a combo amp.', 'That’s a load-bearing idiot. Stand clear.', 'I painted arrows. They think it’s a new dance.', 'Then why am I putting it through college?', 'There’s half a submarine in there. Give it space.', 'Then why did you take my whole fringe?', 'Who put a cup holder on the siege rig?', 'I’ve fixed the feedback.', 'That’ll be my pedalboard. Mind your feet.'], 'kyle': ['Lovely place. Good drainage. Room for an open casket.', 'I’ve booked a minute of silence. It’s our shortest support act.', 'Do you prefer flowers or a donation in your name?', 'Tell them the plot thickens if they pay cash.', 'Can we bury the hatchet after the gig?', 'Is it too soon to sell memorial shirts?'], 'laurelei': ['Storm’s six miles off. I’ve asked it to come in on the chorus.', 'If the runes start smoking, read them a little faster.', 'I wrote your name in rain. Look up.', 'Two inches. It was throwing off the lighting.', 'One lightning strike, coming right up.', 'The sky says you owe it a favour.', 'I can smell lightning.'], 'artie': ['If they ask, this is a very loud residents’ meeting.', 'I borrowed one chord. They can have it back when we’re done.', 'You got a permit to be that ugly?', 'Brutus, we’ve been on stage for nine minutes.', 'A pick. Probably in two instalments.', 'How much trouble can one chord cause?', 'Who owns this building anyway?'], 'radio': ['One more support act. Something’s eating the sound.', 'Back on air.   [H]  Silence banter', 'Green Day left a wake-up call. The hotel wants to know which September.', 'The Clash asked for directions. The satnav still won’t commit.', 'A taxi radio plays tomorrow’s encore. The last note is missing.', 'A kid outside the locked club has a pirate transmitter.', 'Every cab in Manhattan is carrying the set.', 'The crowd lifts the stage right off its wheels.', 'Limp Bizkit put a red cap on the kick drum. It’s the frontman now.', 'Slipknot brought nine masks. Airport security has formed a support group.', 'On the tape, the crowd is singing a verse you haven’t written.', 'A masked kid offers you a blank cassette on the last train.', 'The wheels click out a beat under the bridge.', 'A thousand strangers take the verse in perfect time.', 'Ministry requested a filing cabinet. It’s playing percussion.', 'Nine Inch Nails sent a ruler back. Fair enough.', 'The lift stops at floor thirteen. This shaft only has twelve.', 'The lights cut out. The mine lift has one working battery.', 'A hum travels down the shaft. Miners tap back.', 'The cage returns full of singers in dusty boots.', 'Tool’s fans have calculated the exact spiral of the toilet queue.', 'Dream Theater finished the intro. The car park’s closed.', 'The station clock ticks once for every player. Then once more.', 'A station clock ticks thirteen times. A girl waits at the crossing.', 'She crosses safely. The second hand follows her.', 'The last carriage leaves. Her violin fills the platform.', 'Slayer’s logo just took out two overhead power lines.', 'Megadeth sent a fruit basket. Every grape has a tiny solo.', 'The van radio keeps picking up a girl counting in the band.', 'A stranded van has a bass cab and a busted fan belt.', 'The engine sings in drop D all the way across the bay.', 'The van rolls into the pit. A roadie crowd-surfs it out.', 'Obituary sent a thank-you card. Mum’s a bit worried.', 'Death’s guest list is just a very polite anatomy exam.', 'The drummer remembers a thirteenth name. The ink’s gone.', 'A coffin at soundcheck is knocking in time. The lid is warm.', 'A very cross drummer climbs out. He missed the buffet.', 'A second coffin answers. Now you have stereo.', 'Mayhem’s stage plot is a photocopy of a photocopy of a forest.', 'Darkthrone’s fog machine is a freezer with the door open.', 'Under the chapel ice, a reel of tape is turning backwards.', 'A choir is trapped behind the chapel ice. One candle remains.', 'A small warm hand pushes the key back through.', 'The ice cracks along the harmony. Nobody stops singing.', 'Sleep asked for a longer extension lead. The plug’s still in California.', 'Candlemass ordered a birthday cake. The fire brigade declined.', 'There’s a gap in the sunset exactly the width of a guitar string.', 'In the shade, a vendor sells the last minute of daylight.', 'Sixty seconds of sunlight. Every shadow points east.', 'He gives you the sunset for free and asks for another.', 'Twisted Sister’s dressing room has a walk-in eyebrow cupboard.', 'Poison’s mirror asked for ten minutes alone.', 'The dressing-room mirror still shows one more person than it should.', 'A mirror backstage shows the opening act still playing in 1987.', 'Seven years of bad luck spill out, all wearing leather.', 'A voice trapped for decades finally hits the high note.', 'Sabaton found a tank in the car park. Stryker wants his amp back.', 'Helloween’s pumpkin has a better dressing room than we do.', 'One oath was scratched off the blade. It says “Bring her home.”', 'A young squire has a cardboard sword and a very real dragon.', 'The squire leads a charge. The dragon carries the spare picks.', 'The fog budget is gone. So is half the roof.', 'Finntroll sent a troll to collect the bridge toll. He takes cards.', 'Eluveitie need one more socket for the hurdy-gurdy. Don’t ask.', 'Hold the seed to your ear. You can hear the crowd at the last gig.', 'A street musician offers a seed that rattles like a tiny drum.', 'A tree grows through the boards. Its leaves applaud.', 'An entire lane of drummers falls into step behind you.', 'Týr were promised a battle axe. Catering sent a very sharp cheese knife.', 'Ensiferum’s sword went through baggage claim. Literally.', 'The ship’s log ends with a bar of music. Someone tore out the rest.', 'A boat drifts in with an empty helm and a child’s wooden oar.', 'A fleet of little lights answers from the dark.', 'You bring back a lost sailor who knows all twelve verses.'], 'boss_level12': ['This block goes quiet at midnight.', 'I pulled the plug. Why are the taxis singing?', 'Get those drums off my pavement!', 'First of the month. Pay up in teeth.', 'This is a designated no-dancing zone.', 'Your last train just left without you.', 'Start the bulldozer. Leave the band inside.'], 'boss_level10': ['I’ll sew that smile shut.', 'Someone stop that train!', 'Those mouths were stitched shut!', 'Hold still. I’m nearly done with your smile.', 'I had your face once. It didn’t suit me.', 'I can hear the fillings in your head.', 'There’s only one face left backstage.'], 'boss_level9': ['You clock out when the last heart stops.', 'Who authorised that voltage?', 'Those men signed out years ago.', 'Lunch break’s over. Back in the furnace.', 'Close your eyes. This’ll leave a mark.', 'Let’s get that sound a little flatter.', 'The gauge says we can fit one more in.'], 'boss_level8': ['I own the second between your notes.', 'Give me my second hand back.', 'You were meant to be on that train.', 'Keep your eye on the swing.', 'Try dodging in eleven-eight.', 'I know exactly when you’ll blink.', 'Nobody gets an extra hour for free.'], 'boss_level3': ['I’ll hear your teeth rattle from the bridge.', 'That engine was dead!', 'Who gave the van a wristband?', 'I collect hubcaps. And kneecaps.', 'That was my parking spot.', 'Let’s see how fast those fingers grow back.', 'You can pay the toll in Marshall stacks.'], 'boss_world': ['I’ve saved you a place at the front.', 'Put my drummer back.', 'I only rented one coffin.', 'Take a number. It’s your last one.', 'You’ll feel a little bass pressure.', 'You asked for that face to last forever.', 'I’m here about a noise under the floor.'], 'boss_level2': ['Your breath will freeze before the chorus.', 'Who cut a door in my winter?', 'That note was forbidden.', 'One breath and it’s night forever.', 'Your fingers go first. Then the strings.', 'I only ring this bell for funerals.', 'Kneel. The ceiling’s coming down.'], 'boss_level4': ['I have swallowed louder suns than yours.', 'My shadow has deserted me.', 'That sunset was mine to sell.', 'Every grain in here was once a mountain.', 'Stand there. I want to see your shadow die.', 'I woke up for this? Play slower.', 'You have until the light leaves my hand.'], 'boss_level6': ['I’ll keep your face. You can keep the reviews.', 'That was imported glass!', 'She was never meant to finish that note.', 'Show me your good side. I’ll take it.', 'Keep that lighter away from my head!', 'It’s a tight fit in here. Someone’s got to go.', 'The bar’s closed. The trapdoor’s open.'], 'boss_level5': ['Your heroes left before the gates fell.', 'That blade is made of paper!', 'That dragon was under contract.', 'My master couldn’t be bothered.', 'That shield’s going to get very hot.', 'I’ve taken the sky off the guest list.', 'I’ll be wearing your crown by the chorus.'], 'boss_level7': ['Every root remembers a buried song.', 'That sapling knows my true name.', 'Who taught the street my rhythm?', 'Mind the cracks. Those are my fingers.', 'Dance carefully. The floor has teeth.', 'I can make a drum out of almost anything.', 'I’ve come to collect what you planted.'], 'boss_level11': ['Even the sea will forget your name.', 'Douse those lights!', 'That sailor died beneath my flag.', 'I see twelve sails. How many graves?', 'I crossed a frozen sea to break that guitar.', 'A fine ship. Shame about the middle.', 'Come down here. The acoustics are lovely.']}
root=Path(os.getenv('METAL_ROOT','/data/byron/MetalSurvivors'))
game=root/'playtest-riff-_7mqwhkl/game'
home=Path.home()
hf=Path(os.getenv('METAL_HF_HOME',home/'.cache/ara-pocket-tts/huggingface'))
def token(t):return hashlib.sha256(t.encode()).hexdigest()[:16]
def jobs(mode,role):
    for k,lines in catalog.items():
        if role not in ('all',k):continue
        for t in lines[:1] if mode=='sample' else lines:
            dest=(root/'Legends-auditions'/(k+'.mp3') if mode=='sample' else game/'Audio/Legends'/k/(token(t)+'.mp3'))
            yield k,t,dest
def bootstrap():
    os.environ.update(HF_HOME=str(hf),HF_HUB_OFFLINE='1',TRANSFORMERS_OFFLINE='1',HF_HUB_DISABLE_TELEMETRY='1',CUDA_VISIBLE_DEVICES='',OMP_NUM_THREADS='2',MKL_NUM_THREADS='2')
    if importlib.util.find_spec('pocket_tts'):return
    paths=[os.getenv('METAL_PYTHON',''),home/'.local/share/lu-labs/voice/venv/bin/python',home/'.local/share/dio-pocket-tts/venv/bin/python']
    paths.extend(Path('/data/byron/lilith-local').glob('vesper-*/bin/python'))
    paths.extend(Path('/data/byron/lilith-local').glob('vesper-*/*venv/bin/python'))
    paths.extend((home/'.local/share').glob('*pocket*/*venv/bin/python'))
    if os.environ.get('METAL_TTS_REEXEC'):sys.exit('Cannot import pocket_tts from '+sys.executable)
    os.environ['METAL_TTS_REEXEC']='1'
    for p in paths:
        p=Path(p)
        if p.is_absolute() and p.is_file() and any(p.parents[1].glob('lib/python*/site-packages/pocket_tts/__init__.py')):
            print('Using',p,flush=True)
            os.execv(str(p),[str(p),str(Path(__file__).resolve()),*sys.argv[1:]])
    sys.exit('Pocket TTS environment missing. Set METAL_PYTHON to the Python executable used for Scriptorium R14A.')
def casting(role,voices):
    i=list(catalog).index(role)
    pitch=[.94,.91,.84,1.03,.96,.93,.88,.92,.86,1.04,1.0,.97,1.01][i] if i<13 else .78+.025*(i%6)
    male=[v for v in ('george','michael','paul') if v in voices]
    female=[v for v in ('jane','vera') if v in voices]
    pool=(female if role in ('laurelei','radio') else male) or sorted(voices)
    v=pool[i%len(pool)]
    if v in female and role not in ('laurelei','radio'):pitch*=.88
    return v,pitch
def encode(raw,sr,pitch,role,dest):
    dest.parent.mkdir(parents=True,exist_ok=True)
    filters=f'asetrate={round(sr*pitch)},aresample=24000,atempo={1/pitch:.4f},highpass=f=75'
    if role.startswith('boss_'):filters+=',aecho=0.8:0.8:66:0.28'
    if role=='radio':filters+=',highpass=f=320,lowpass=f=3650'
    filters+=',alimiter=limit=0.89:level=false'
    with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
        out=Path(tmp)/'voice.mp3'
        subprocess.run(['ffmpeg','-loglevel','error','-threads','1','-f','s16le','-ar',str(sr),'-ac','1','-i','pipe:0','-af',filters,'-c:a','libmp3lame','-b:a','96k',str(out)],input=raw,check=True)
        if out.stat().st_size<1000:raise ValueError('Empty MP3')
        os.link(out,dest)
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('mode',choices=['sample','render','status'],nargs='?',default='sample')
    ap.add_argument('role',choices=['all',*catalog],nargs='?')
    a=ap.parse_args()
    items=list(jobs(a.mode,a.role or ('malcolm' if a.mode=='sample' else 'all')))
    pending=[row for row in items if not row[2].exists()]
    print(len(items)-len(pending),'existing of',len(items),'preserved')
    if not pending or a.mode=='status':return
    if a.mode=='render':
        gd=game/'Career/legends.gd'
        if not gd.exists() or 'Audio/Legends/' not in gd.read_text():sys.exit('Install the R11 voice playback support first.')
    if not root.is_dir() or not shutil.which('ffmpeg'):sys.exit('Need the Metal Survivors folder and ffmpeg.')
    bootstrap()
    cache=hf/'hub/models--kyutai--pocket-tts-without-voice-cloning/snapshots'
    voices={f.stem for f in cache.glob('*/languages/english/embeddings/*.safetensors') if f.is_file()}
    if not voices:sys.exit('No cached stock voices found under '+str(cache))
    print('Cached voices',sorted(voices))
    def guard():
        if shutil.disk_usage(root).free<512*1024**2 or int(next(x.split()[1] for x in Path('/proc/meminfo').read_text().splitlines() if x.startswith('MemAvailable:')))<3000*1024:
            sys.exit('Low disk or RAM. Resume later with the same command.')
    guard()
    os.nice(10)
    import torch,numpy as np
    from pocket_tts import TTSModel
    torch.set_num_threads(2)
    torch.set_num_interop_threads(1)
    model=TTSModel.load_model(language='english',temp=.6)
    states={}
    with torch.inference_mode():
        for i,(role,t,dest) in enumerate(pending,1):
            guard()
            v,pitch=casting(role,voices)
            print(i,'/',len(pending),role,v,t,flush=True)
            if v not in states:states[v]=model.get_state_for_audio_prompt(v)
            torch.manual_seed(int(token(t)[:8],16))
            y=model.generate_audio(states[v],t).detach().cpu().numpy().reshape(-1)
            sr=int(model.sample_rate)
            if not .2<=len(y)/sr<=25 or not np.isfinite(y).all() or np.max(np.abs(y))<.001:sys.exit('Invalid clip. No write for '+t)
            encode(np.round(y*(.83/np.max(np.abs(y)))*32767).astype('<i2').tobytes(),sr,pitch,role,dest)
            print(dest)
if __name__=='__main__':main()
