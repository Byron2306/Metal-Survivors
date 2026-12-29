"""Metal Survivors • local ElevenLabs casting assistant. No key saved. Run without flags for instructions."""
from pathlib import Path
import argparse,getpass,hashlib,json,os,re,shutil,subprocess,sys,tempfile,urllib.request,urllib.parse,urllib.error
root=Path(os.environ.get("METAL_ROOT","/data/byron/MetalSurvivors")).resolve()
game=root/'playtest-riff-_7mqwhkl/game'
castfile=root/'legends-cast.json'
out=game/'Audio/Legends'
catalog={'axel': ['If somebody goes down, pick ’em up. Then go absolutely feral.', 'I said open the pit. Who opened a second pit inside it?', 'Big lad. Bet he needs a hand getting back up.', 'Who taught the pit to move in formation?', 'Don’t look down. I lost a boot in there.', 'That’s a stage dive, Mal. He’ll be back.', 'For her? Always.'], 'lucias': ['Quiet. I want to hear the frost break on the first chord.', 'I have spent nine winters perfecting this miserable expression.', 'I’ve buried warmer welcomes.', 'You put a tiny scarf on my candle.', 'I can hear you smiling.', 'I heard her too. Keep playing.'], 'brutus': ['Entry’s free. Return your empties. That’s our petrol money.', 'I need a receipt for the barrel. Don’t ask why it’s screaming.', 'You’re barred. And I want my stool back.', 'You can hear my teeth chattering. Different thing.', 'You can’t claim a keg as a dependent.', 'Last orders!', 'You’re welcome. It swivels.', 'Tell it the next round’s on me.', 'I’ve got the receipts. Do you want them by city?'], 'aiden': ['Back row, put your hands up. Good. Now I can find north.', 'The spear? Mic stand. The pointy bit was a management decision.', 'On my mark. Back row leads this one.', 'It looked cold. Don’t tell the others.', 'Your compass keeps pointing at my amp.', 'Did you move my north star?'], 'doug': ['There’s a queue under the floor. Half of them are on the list.', 'Someone’s knocking in seven. That’ll be the old drummer.', 'You’re early. I haven’t dug anything.', 'The dead want a word about your rates.', 'There’s a ghost in the monitor.', 'I’m wearing mine. The date’s wrong.'], 'jesse': ['One pick for the strings. One for the lock on the green room.', 'I’ve got a clean edge and a very dirty signal.', 'Hold still. Your fringe is uneven.', 'Left one? It’s doing better than we are.', 'If I lend you this pick, what comes back?', 'I can split a hair at twenty paces.', 'Put it back. That was the solo.', 'Fine. But you’re labelling the grave this time.'], 'malcolm': ['Starboard stack’s leaking. If it sinks, we’re acoustic.', 'Which one of you put a landlocked city on my sailing chart?', 'All hands on deck. Yes, even the loose ones.', 'The fog’s too thick. I need a lighthouse.', 'Man overboard!', 'At this point? Mostly the drummer’s bank.'], 'xavier': ['I’ll play the low part. Leave the high part open for her.', 'Two leads on the desk, please. Don’t unplug the other one.', 'She always took the solo here. Give me a bar.', 'Tell him to sing closer to the mic.', 'Can you leave two beats empty after the bridge?', 'I thought I heard her in the crowd.'], 'stryker': ['Ground’s good. Cables are good. Roof’s somebody else’s problem.', 'Technically it’s a tank. For tax purposes it’s a combo amp.', 'That’s a load-bearing idiot. Stand clear.', 'I painted arrows. They think it’s a new dance.', 'Then why am I putting it through college?', 'There’s half a submarine in there. Give it space.', 'Then why did you take my whole fringe?', 'Who put a cup holder on the siege rig?', 'I’ve fixed the feedback.', 'That’ll be my pedalboard. Mind your feet.'], 'kyle': ['Lovely place. Good drainage. Room for an open casket.', 'I’ve booked a minute of silence. It’s our shortest support act.', 'Do you prefer flowers or a donation in your name?', 'Tell them the plot thickens if they pay cash.', 'Can we bury the hatchet after the gig?', 'Is it too soon to sell memorial shirts?'], 'laurelei': ['Storm’s six miles off. I’ve asked it to come in on the chorus.', 'If the runes start smoking, read them a little faster.', 'I wrote your name in rain. Look up.', 'Two inches. It was throwing off the lighting.', 'One lightning strike, coming right up.', 'The sky says you owe it a favour.', 'I can smell lightning.'], 'artie': ['If they ask, this is a very loud residents’ meeting.', 'I borrowed one chord. They can have it back when we’re done.', 'You got a permit to be that ugly?', 'Brutus, we’ve been on stage for nine minutes.', 'A pick. Probably in two instalments.', 'How much trouble can one chord cause?', 'Who owns this building anyway?'], 'radio': ['One more support act. Something’s eating the sound.', 'Back on air.   [H]  Silence banter', 'Green Day left a wake-up call. The hotel wants to know which September.', 'The Clash asked for directions. The satnav still won’t commit.', 'A taxi radio plays tomorrow’s encore. The last note is missing.', 'A kid outside the locked club has a pirate transmitter.', 'Every cab in Manhattan is carrying the set.', 'The crowd lifts the stage right off its wheels.', 'Limp Bizkit put a red cap on the kick drum. It’s the frontman now.', 'Slipknot brought nine masks. Airport security has formed a support group.', 'On the tape, the crowd is singing a verse you haven’t written.', 'A masked kid offers you a blank cassette on the last train.', 'The wheels click out a beat under the bridge.', 'A thousand strangers take the verse in perfect time.', 'Ministry requested a filing cabinet. It’s playing percussion.', 'Nine Inch Nails sent a ruler back. Fair enough.', 'The lift stops at floor thirteen. This shaft only has twelve.', 'The lights cut out. The mine lift has one working battery.', 'A hum travels down the shaft. Miners tap back.', 'The cage returns full of singers in dusty boots.', 'Tool’s fans have calculated the exact spiral of the toilet queue.', 'Dream Theater finished the intro. The car park’s closed.', 'The station clock ticks once for every player. Then once more.', 'A station clock ticks thirteen times. A girl waits at the crossing.', 'She crosses safely. The second hand follows her.', 'The last carriage leaves. Her violin fills the platform.', 'Slayer’s logo just took out two overhead power lines.', 'Megadeth sent a fruit basket. Every grape has a tiny solo.', 'The van radio keeps picking up a girl counting in the band.', 'A stranded van has a bass cab and a busted fan belt.', 'The engine sings in drop D all the way across the bay.', 'The van rolls into the pit. A roadie crowd-surfs it out.', 'Obituary sent a thank-you card. Mum’s a bit worried.', 'Death’s guest list is just a very polite anatomy exam.', 'The drummer remembers a thirteenth name. The ink’s gone.', 'A coffin at soundcheck is knocking in time. The lid is warm.', 'A very cross drummer climbs out. He missed the buffet.', 'A second coffin answers. Now you have stereo.', 'Mayhem’s stage plot is a photocopy of a photocopy of a forest.', 'Darkthrone’s fog machine is a freezer with the door open.', 'Under the chapel ice, a reel of tape is turning backwards.', 'A choir is trapped behind the chapel ice. One candle remains.', 'A small warm hand pushes the key back through.', 'The ice cracks along the harmony. Nobody stops singing.', 'Sleep asked for a longer extension lead. The plug’s still in California.', 'Candlemass ordered a birthday cake. The fire brigade declined.', 'There’s a gap in the sunset exactly the width of a guitar string.', 'In the shade, a vendor sells the last minute of daylight.', 'Sixty seconds of sunlight. Every shadow points east.', 'He gives you the sunset for free and asks for another.', 'Twisted Sister’s dressing room has a walk-in eyebrow cupboard.', 'Poison’s mirror asked for ten minutes alone.', 'The dressing-room mirror still shows one more person than it should.', 'A mirror backstage shows the opening act still playing in 1987.', 'Seven years of bad luck spill out, all wearing leather.', 'A voice trapped for decades finally hits the high note.', 'Sabaton found a tank in the car park. Stryker wants his amp back.', 'Helloween’s pumpkin has a better dressing room than we do.', 'One oath was scratched off the blade. It says “Bring her home.”', 'A young squire has a cardboard sword and a very real dragon.', 'The squire leads a charge. The dragon carries the spare picks.', 'The fog budget is gone. So is half the roof.', 'Finntroll sent a troll to collect the bridge toll. He takes cards.', 'Eluveitie need one more socket for the hurdy-gurdy. Don’t ask.', 'Hold the seed to your ear. You can hear the crowd at the last gig.', 'A street musician offers a seed that rattles like a tiny drum.', 'A tree grows through the boards. Its leaves applaud.', 'An entire lane of drummers falls into step behind you.', 'Týr were promised a battle axe. Catering sent a very sharp cheese knife.', 'Ensiferum’s sword went through baggage claim. Literally.', 'The ship’s log ends with a bar of music. Someone tore out the rest.', 'A boat drifts in with an empty helm and a child’s wooden oar.', 'A fleet of little lights answers from the dark.', 'You bring back a lost sailor who knows all twelve verses.'], 'boss_level12': ['This block goes quiet at midnight.', 'I pulled the plug. Why are the taxis singing?', 'Get those drums off my pavement!', 'First of the month. Pay up in teeth.', 'This is a designated no-dancing zone.', 'Your last train just left without you.', 'Start the bulldozer. Leave the band inside.'], 'boss_level10': ['I’ll sew that smile shut.', 'Someone stop that train!', 'Those mouths were stitched shut!', 'Hold still. I’m nearly done with your smile.', 'I had your face once. It didn’t suit me.', 'I can hear the fillings in your head.', 'There’s only one face left backstage.'], 'boss_level9': ['You clock out when the last heart stops.', 'Who authorised that voltage?', 'Those men signed out years ago.', 'Lunch break’s over. Back in the furnace.', 'Close your eyes. This’ll leave a mark.', 'Let’s get that sound a little flatter.', 'The gauge says we can fit one more in.'], 'boss_level8': ['I own the second between your notes.', 'Give me my second hand back.', 'You were meant to be on that train.', 'Keep your eye on the swing.', 'Try dodging in eleven-eight.', 'I know exactly when you’ll blink.', 'Nobody gets an extra hour for free.'], 'boss_level3': ['I’ll hear your teeth rattle from the bridge.', 'That engine was dead!', 'Who gave the van a wristband?', 'I collect hubcaps. And kneecaps.', 'That was my parking spot.', 'Let’s see how fast those fingers grow back.', 'You can pay the toll in Marshall stacks.'], 'boss_world': ['I’ve saved you a place at the front.', 'Put my drummer back.', 'I only rented one coffin.', 'Take a number. It’s your last one.', 'You’ll feel a little bass pressure.', 'You asked for that face to last forever.', 'I’m here about a noise under the floor.'], 'boss_level2': ['Your breath will freeze before the chorus.', 'Who cut a door in my winter?', 'That note was forbidden.', 'One breath and it’s night forever.', 'Your fingers go first. Then the strings.', 'I only ring this bell for funerals.', 'Kneel. The ceiling’s coming down.'], 'boss_level4': ['I have swallowed louder suns than yours.', 'My shadow has deserted me.', 'That sunset was mine to sell.', 'Every grain in here was once a mountain.', 'Stand there. I want to see your shadow die.', 'I woke up for this? Play slower.', 'You have until the light leaves my hand.'], 'boss_level6': ['I’ll keep your face. You can keep the reviews.', 'That was imported glass!', 'She was never meant to finish that note.', 'Show me your good side. I’ll take it.', 'Keep that lighter away from my head!', 'It’s a tight fit in here. Someone’s got to go.', 'The bar’s closed. The trapdoor’s open.'], 'boss_level5': ['Your heroes left before the gates fell.', 'That blade is made of paper!', 'That dragon was under contract.', 'My master couldn’t be bothered.', 'That shield’s going to get very hot.', 'I’ve taken the sky off the guest list.', 'I’ll be wearing your crown by the chorus.'], 'boss_level7': ['Every root remembers a buried song.', 'That sapling knows my true name.', 'Who taught the street my rhythm?', 'Mind the cracks. Those are my fingers.', 'Dance carefully. The floor has teeth.', 'I can make a drum out of almost anything.', 'I’ve come to collect what you planted.'], 'boss_level11': ['Even the sea will forget your name.', 'Douse those lights!', 'That sailor died beneath my flag.', 'I see twelve sails. How many graves?', 'I crossed a frozen sea to break that guitar.', 'A fine ship. Shame about the middle.', 'Come down here. The acoustics are lovely.']}
def token(t):return hashlib.sha256(t.encode()).hexdigest()[:16]
def target(role,t):return out/role/(token(t)+'.mp3')
def api(path,payload=None):
    if not hasattr(api,'key'):
        api.key=os.environ.get('ELEVENLABS_API_KEY') or getpass.getpass("ElevenLabs API key (hidden, never saved) ").strip()
    if not api.key:sys.exit("Key required for ElevenLabs access only.")
    req=urllib.request.Request('https://api.elevenlabs.io/'+path, None if payload is None else json.dumps(payload).encode(),headers={'xi-api-key':api.key,'Content-Type':'application/json'})
    class LocalOnly(urllib.request.HTTPRedirectHandler):
        def redirect_request(self,*args):return None
    try:
        with urllib.request.build_opener(LocalOnly).open(req,timeout=65) as stream:
            data=stream.read()
            if payload is not None:
                if not stream.headers.get_content_type().startswith('audio/') or len(data)<512:sys.exit('Unexpected response. Check generation history before trying again.')
                return data
            return json.loads(data)
    except urllib.error.HTTPError as e:sys.exit('ElevenLabs HTTP '+str(e.code)+'. Check voice access, permissions and quota. Existing clips kept.')
    except (OSError,ValueError):sys.exit('No usable response. Check ElevenLabs history before submitting again.')
def atomic(p,data):
    p.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=p.parent,delete=False) as f:f.write(data)
    os.replace(f.name,p)
def listen(p):
    for exe,opts in [('ffplay',['-autoexit','-nodisp','-loglevel','error']),('mpv',['--no-video']),('play',[])]:
        if shutil.which(exe):subprocess.run([exe,*opts,str(p)]);return
    print('Open in an audio player:',p)
def safe(s):return ''.join(x for x in str(s) if x.isprintable())[:120]
def assign(role,v):
    vid=v['voice_id']
    if not re.fullmatch('[A-Za-z0-9_-]{5,100}',vid):sys.exit('Invalid voice ID.')
    row={'voice_id':vid,'name':safe(v.get('voice_name') or v.get('name',vid)),'model_id':v.get('model_id') or 'eleven_multilingual_v2'}
    settings={k:x for k,x in (v.get('settings') or {}).items() if k in ('stability','similarity_boost','style','use_speaker_boost') and isinstance(x,(int,float))}
    if 'stability' in settings and 'similarity_boost' in settings:row['voice_settings']=settings
    if cfg.get(role,{}).get('voice_id')!=vid and any(target(role,t).exists() for t in catalog[role]):
        sys.exit('Move existing clips to a backup before recasting '+str(out/role))
    cfg[role]=row
    atomic(castfile,json.dumps(cfg,indent=2).encode())
    print('Cast',role,'as',row['name'],'• no speech generated.')
def run():
    global cfg
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=['status','original','history','cast','assign','sample','render'],nargs='?',default='status')
    parser.add_argument('role',nargs='?',default='axel')
    parser.add_argument('query',nargs='?',default='')
    a=parser.parse_args()
    if a.role not in catalog and not(a.action=='render' and a.role=='all'):sys.exit('Choose one of '+', '.join(catalog))
    cfg=json.loads(castfile.read_text()) if castfile.exists() else {}
    if a.action=='status':
        for r,lines in catalog.items():print('%18s  %2d/%2d  %s'%(r,sum(target(r,t).exists() for t in lines),len(lines),cfg.get(r,{}).get('name','uncast')))
        print('''Examples with the script name omitted
 original axel                 play local reference clips
 history axel "a few words"    find old speech by phrase and select a voice
 cast axel                     browse current voices and select a replacement
 cast axel "voice name"        narrow the list
 assign axel VOICE_ID          use a known voice ID
 sample axel                   generate and play the opening line after confirmation
 render axel                   fill missing lines for this role after confirmation
 render all                    fill missing lines for all assigned roles after confirmation
Only use voices you are authorised to use. No API key is stored in the game.
Keep the private cast file outside git. Back up generated clips before recasting.''')
        return
    if a.action=='original':
        sources=sorted((game/'Audio/SoundEffect').glob(a.role+'*.mp3'))
        if a.role=='laurelei':sources+=list((game/'Audio/SoundEffect').glob('laurelie*.mp3'))
        if not sources:sys.exit("No reference clips found.")
        for f in sources:
            if f.stat().st_size>512: print(f.name);listen(f)
        return
    if a.action=='assign':return assign(a.role,{'voice_id':a.query})
    if a.action in ['history','cast']:
        old=a.action=='history'
        if old and not a.query.strip():sys.exit('Supply a short phrase from the original recording to search for.')
        query={'page_size':50}
        if a.query:query['search']=a.query
        if old:query['source']='TTS'
        result=api(('v1/history?' if old else 'v2/voices?')+urllib.parse.urlencode(query))
        voices=[v for v in result['history' if old else 'voices'] if v.get('voice_id')]
        for i,v in enumerate(voices,1):print(i,safe(v.get('voice_name') or v.get('name')),safe(v.get('text') or v.get('labels') or ''))
        if not voices:print('No matches. Use cast with another search.');return
        if result.get('has_more'):print('Showing the first page. Narrow the search if needed.')
        x=input('Number to assign, or Enter to cancel > ').strip()
        if x.isdigit() and 1<=int(x)<=len(voices):assign(a.role,voices[int(x)-1])
        return
    if not (game/'Career/legends.gd').exists() or 'func voice_path' not in (game/'Career/legends.gd').read_text():sys.exit('Install R11A first.')
    jobs=[]
    for role in catalog if a.role=='all' else [a.role]:
        if role not in cfg:continue
        lines=catalog[role][:1] if a.action=='sample' else catalog[role]
        for t in lines:
            f=target(role,t)
            if f.resolve()!=f:sys.exit('Unexpected link at '+str(f))
            if f.exists():
                if a.action=='sample':listen(f)
            else:jobs.append((role,t,f))
    if not jobs:print('No missing clips for assigned voices.');return
    print(len(jobs),'new clips,',sum(len(t) for _,t,_ in jobs),'text characters. ElevenLabs usage charges may apply.')
    if a.action=='sample':print(jobs[0][1])
    if input('Type GENERATE to send these lines to ElevenLabs and spend credits > ')!='GENERATE':return
    for role,t,f in jobs:
        voice=cfg[role]
        if not re.fullmatch('[A-Za-z0-9_-]{5,100}',voice['voice_id']):sys.exit('Invalid ID')
        payload={'text':t,'model_id':voice['model_id']}
        if 'voice_settings' in voice:payload['voice_settings']=voice['voice_settings']
        clip=api('v1/text-to-speech/'+voice['voice_id']+'?output_format=mp3_44100_128',payload)
        atomic(f,clip);print(role,f.name,flush=True)
        if a.action=='sample':listen(f)
if __name__=='__main__':run()
