"""Original sound design for the three attacks. All cues use the same 60 Hz clock as Godot."""
from pathlib import Path
import wave
import numpy as np

ROOT=Path(__file__).resolve().parent
RATE=48000
FRAME=RATE//60
TAU=np.pi*2
RNG=np.random.default_rng(3971)

def at(time, wave, pan=0.):
    pos=round(time*FRAME)
    if pos>=len(buf): return
    wave=wave[:len(buf)-pos]
    stereo=np.array([np.sqrt(1-pan),np.sqrt(1+pan)])
    buf[pos:pos+len(wave)]+=wave[:,None]*stereo

def timebase(length):
    return np.arange(int(RATE*length))/RATE

def envelope(t, rise, decay):
    return (1-np.exp(-t/rise))*np.exp(-t/decay)*np.clip((t[-1]-t)/.02,0,1)

def breath(t0, length, amp, freq=800, octaves=1., tail=.35, pan=0.):
    t=timebase(length)
    hz=np.fft.rfftfreq(len(t),1/RATE)
    dist=np.log2(np.maximum(hz,1.)/freq)/octaves
    n=np.fft.irfft(np.fft.rfft(RNG.normal(size=len(t)))*np.exp(-dist**2*1.75),n=len(t))
    n=n/max(np.std(n),1.e-8)
    x=t/length
    env=np.where(x<tail,np.sin(x/tail*np.pi*.5)**2,np.cos((x-tail)/(1-tail)*np.pi*.5)**4)
    at(t0,n*env*amp,pan)

def tone(t0,freq,amp,decay,shift=0.,rise=.002,pan=0.,vib=0.):
    t=timebase(decay*6)
    phase=TAU*(freq*t+freq*.038*shift*(1.-np.exp(-t/.038)))+vib*np.sin(t*35)
    at(t0,np.sin(phase)*envelope(t,rise,decay)*amp,pan)

def swipe(t0,frames,level,pan,dark=1.):
    t=timebase(frames/60)
    u=t/t[-1]
    g=np.sin(u*np.pi)**2.6
    f=(180+710*np.exp(-((u-.49)*4.3)**2))*dark
    at(t0,.009*level*np.sin(TAU*np.cumsum(f)/RATE)*g,pan)
    for i,(amp,freq) in enumerate([(.047,204),(.081,412),(.05,1060),(.024,2400)]):
        breath(t0+(2-i*.65),frames/60,level*amp,freq*dark,1.34,.45,pan)

def wood(t0,level=1.,pan=.34):
    for f,a,d,b in [(88,.27,.081,.74),(138,.16,.074,.18),(276,.083,.051,.14),(514,.08,.036,.022),(759,.05,.041,.014),(1338,.045,.024,.007)]:
        tone(t0,f,a*level,d,b,.0009,pan)
    breath(t0,.159,.093*level,519,.88,.05,pan)
    breath(t0,.096,.069*level,2286,1.32,.044,pan)
    breath(t0+.94,.102,.06*level,183,1.,.042,pan)

def ping(t0,base,level,pan):
    for f,a,d in [(1.,.091,.14),(1.498,.046,.122),(2.022,.052,.16),(2.117,.022,.19),(3.735,.016,.08)]:
        tone(t0,base*f,a*level,d,.024,.002,pan,.13)

def step(t0,pan):
    breath(t0,.15,.035,224,.8,.094,pan)
    breath(t0-1,.15,.014,1340,1.45,.23,pan)
    tone(t0,94,.079,.039,.4,.005,pan)

def synth(which, cuts=3):
    if which==0:
        breath(17,.35,.016,607,1.3,.6,.25)
        tone(25,783,.021,.21,.005,.054,.13)
        for start,hit,scale,ratio,side in [(29,40,.9,1.05,1),(65,76,1.02,.92,-1)][:cuts]:
            swipe(start,16,scale,.26*side,ratio)
            wood(hit,.73*scale,-.05*side)
            ping(hit,702*ratio,.71,-.17*side)
            breath(hit+3,.17,.029*scale,3128,.7,.15,-.35*side)
            ping(hit+4.3,1053*ratio,.16,-.33*side)
        step(37,.12)
        # Use the same random stream for the other weapons as the first studio.
        # The additional chord and weight shift get their own deterministic noise.
        swipe([59,96,137][cuts-1],24,.2,-.18 if cuts!=2 else .18,.8)
        step([81,114,156][cuts-1],.2)
        if cuts==3:
            state=RNG.bit_generator.state
            breath(91,.33,.021,280,1.48,.55,.29)
            tone(95,329.628,.022,.19,-.003,.055,.22)
            swipe(106,17,1.22,.04,.76)
            wood(117,.89,-.08)
            tone(117,66,.197,.119,.77,.0014,.02)
            tone(117,166,.141,.066,.25,.003,-.04)
            ping(117,528,.75,-.21)
            ping(118.5,792,.36,-.23)
            breath(119,.25,.045,2640,.9,.09,-.37)
            tone(121,1056,.043,.23,.015,.005,-.36)
            RNG.bit_generator.state=state
    elif which==1:
        for at_frame in (26,242):
            breath(at_frame-11,.38,.014,718,1.22,.51,-.41)
            wood(at_frame,.15,-.31)
            ping(at_frame+1,1196,.38,-.34)
            tone(at_frame+3,784,.024,.06,.016,.004,-.21)
        swipe(30,17,.245,-.22,.6)
        swipe(75,22,.23,-.23,.69)
        step(97,-.35)
        # Three fibres settle, followed by a pitched creak under tension.
        for f in (98,100,101.5):
            breath(f,.047,.019,1516,.83,.13,-.39)
            tone(f,524,.041,.021,.18,.0007,-.41)
        for q in (106,110,115,121,126):
            pitch=291+(q-106)*8
            breath(q,.147,.013,728,.8,.52,-.34)
            tone(q,pitch,.006,.048,-.03,.013,-.28,.25)
            tone(q,pitch*1.98,.005,.041,-.021,.014,-.26,.19)
            breath(q,.09,.014,1400,.61,.088,-.34)
        tone(121,659,.016,.24,-.03,.119,-.28)
        ping(137,1318,.22,-.24)
        for f,a in [(186,.056),(367,.064),(561,.047),(743,.046),(1110,.028),(1518,.016)]:
            tone(150.4,f,a,.037,.053,.00055,-.37,.31)
        breath(150,.064,.115,1926,1.8,.076,-.36)
        breath(151,.038,.09,3991,1.35,.026,-.36)
        breath(151,.097,.115,560,1.64,.023,-.37)
        swipe(150,13,.72,.15,1.54)
        wood(165,1.06,.46)
        tone(165,248,.078,.116,.132,.001,.43,.42)
        tone(166,979,.022,.142,.13,.001,.43,.86)
        breath(174,.44,.017,686,1.1,.41,-.39)
        step(203,-.25)
        swipe(220,24,.193,-.26,.72)
    else:
        breath(16,.39,.021,451,1.2,.39,.34)
        tone(24,146.83,.085,.52,-.23,.14,.34)
        for i,f in enumerate([293.665,440.,587.33,880.,1108.73]):
            tone(26+i*6,f,.068-i*.005,.39,.018,.034,.37-i*.044,.32)
            tone(26+i*6,f*1.006,.021,.39,-.011,.037,.37-i*.038,.31)
        breath(29,.76,.031,1136,1.06,.79,.237)
        for i in range(6):
            tone(40+i*4.8,[1174.66,1318.5,1479.9,1760.,2217.46,2349.32][i],.015,.08,.003,.007,.36)
        # The right boot lands as the seal completes. A glassy note
        # catches each new layer of the circle, then the bolt breaks free.
        step(49,.24)
        ping(37,880.,.16,.25)
        ping(52,1174.66,.24,.12)
        tone(63,293.665,.066,.121,-.4,.035,.18,.19)
        swipe(63,19,.38,.1,.75)
        tone(74,110,.148,.143,1.05,.001,.16)
        ping(74,880,.58,-.04)
        swipe(74,19,.608,-.28,1.24)
        wood(90,.73,-.42)
        tone(90,73.416,.25,.182,.52,.003,-.41)
        breath(90,.38,.067,386,.87,.07,-.28)
        for j,f in enumerate([587.33,880.,1174.66,1318.51,1760.]):
            tone(90+j*2,f,.072/(1+.21*j),.275,.014,.004,-.43+.076*j,.183)
        step(124,.34)

def save(path,wav):
    if np.max(np.abs(wav))>1.: raise ValueError('clip')
    data=(32767*wav).round().astype('<i2').tobytes()
    with wave.open(str(path),'wb') as f:
        f.setparams((2,2,RATE,0,'NONE','NONE'))
        f.writeframes(data)
    return data

if __name__=='__main__':
    (ROOT/'Captures').mkdir(exist_ok=True)
    (ROOT/'Studio/sound').mkdir(exist_ok=True)
    clips=[]
    for i,(name,length) in enumerate([('crosscut',180),('willow_shot',270),('starbolt',162)]):
        buf=np.zeros((length*FRAME,2))
        synth(i)
        reverberated=buf.copy()
        for delay,gain in [(.037,.074),(.082,.065),(.146,.039),(.219,.031),(.312,.028)]:
            n=round(delay*RATE)
            reverberated[n:]+=gain*buf[:-n,::-1]
        a=np.tanh(reverberated*1.15)*.88
        a[-3600:]*=np.linspace(1,0,3600)[:,None]
        clips.append(a)
        raw=save(ROOT/'Captures'/f'{name}.wav',a)
        (ROOT/'Studio/sound'/f'{name}.pcm').write_bytes(raw)
        print(name, len(a)/RATE, 'peak', round(np.abs(a).max(),4))
    save(ROOT/'Captures'/'normal.wav',np.concatenate(clips))
    # Reuse each shared opening exactly, including the note decay across the join.
    state=RNG.bit_generator.state
    for cuts,name,length,split in [(1,'single_cut',106,51),(2,'twin_cut',138,87)]:
        RNG=np.random.default_rng(3971)
        buf=np.zeros((length*FRAME,2))
        synth(0,cuts)
        reverberated=buf.copy()
        for delay,gain in [(.037,.074),(.082,.065),(.146,.039),(.219,.031),(.312,.028)]:
            n=round(delay*RATE)
            reverberated[n:]+=gain*buf[:-n,::-1]
        a=np.tanh(reverberated*1.15)*.88
        join=(split+1)*FRAME
        blend=np.linspace(0,1,FRAME*3)[:,None]
        a[:join]=clips[0][:join]
        a[join:join+len(blend)]=clips[0][join:join+len(blend)]*(1.-blend)+a[join:join+len(blend)]*blend
        a[-3600:]*=np.linspace(1,0,3600)[:,None]
        raw=save(ROOT/'Captures'/f'{name}.wav',a)
        (ROOT/'Studio/sound'/f'{name}.pcm').write_bytes(raw)
    RNG.bit_generator.state=state
    # The bow still has the same string, shaft and impact. Only the two
    # transitions get an alternative cue when kept in the Item Box.
    back=clips[1]
    buf=np.zeros_like(back)
    for side in (0,1):
        notes=[523.25,783.995,1046.5,1568.,2093.]
        if side: notes.reverse()
        for i,hz in enumerate(notes):
            f=(227. if side else 14.)+i*4.5
            tone(f,hz,.044-.003*i,.112,-.044 if side else .021,.01,.28,.104)
            tone(f+.45,hz*1.491,.018,.106,.01,.012,.19,.137)
        breath(228. if side else 11.,.486,.024,1831,1.45,.66 if side else .38,.34)
        breath(229. if side else 14.,.409,.042,408,1.21,.58 if side else .43,.23)
        ping(249. if side else 22.,783.99,.42,.26)
    tone(40.,659.255,.047,.149,.16,.003,.2,.29)
    tone(40.,1318.51,.031,.13,.07,.003,.2,.33)
    breath(41.,.118,.026,1410,1.1,.061,.2)
    # The two bow tracks match sample for sample through the attack.
    f=np.arange(len(back))[:,None]/FRAME
    mix=np.clip((f-50)/14,0,1)*np.clip((221-f)/6,0,1)
    call=back*mix+buf*np.clip((68-f)/13,0,1)+buf*np.clip((f-221)/5,0,1)
    call[-6000:]*=np.linspace(1,0,6000)[:,None]
    raw=save(ROOT/'Captures'/'willow_call.wav',call)
    (ROOT/'Studio/sound/willow_call.pcm').write_bytes(raw)
    save(ROOT/'Captures'/'box.wav',np.concatenate((clips[0],call,clips[2])))
    save(ROOT/'Captures'/'both.wav',back*np.array([.68,.32])+call*np.array([.32,.68]))
    # A loop with matching endpoints fills the indefinite practice hold.
    t=timebase(3.)
    chord=np.zeros((len(t),2))
    for i,(hz,gain) in enumerate([(146+2/3,.028),(293+2/3,.039),(440.,.024),(587+1/3,.016),(880.,.011),(1174+2/3,.006)]):
        amp=gain*(.71+.22*np.sin(TAU*t*(i%3+1)/3+i))
        for ch in (0,1):
            detune=.09*np.sin(TAU*t/3+ch+i)*np.sin(4*TAU*t)
            chord[:,ch]+=amp*np.sin(TAU*t*hz+detune+.15*ch)
    data=(32767*chord).round().astype('<i2').tobytes()
    (ROOT/'Studio/sound/hold.pcm').write_bytes(data)

    # A short metal and leather response. All lengths use the same prefix
    # so a later tap can extend the combination without a change in timbre.
    for links,source in enumerate(('single_cut','twin_cut','crosscut'),1):
        RNG=np.random.default_rng(782)
        src=np.fromfile(ROOT/'Studio/sound'/f'{source}.pcm',dtype='<i2').reshape(-1,2)/32767.
        buf=np.zeros_like(src)
        breath(18,.22,.019,437,.99,.41,-.19)
        tone(22,411,.016,.055,.12,.002,-.13)
        for i,hit in enumerate((40,76,117)[:links]):
            scale=[1.,1.072,.78][i]
            side=[-.12,.12,.0][i]
            for hz,amp,decay in [(273,.16,.117),(483,.116,.213),(798,.091,.186),(1326,.047,.17),(1891,.034,.09),(3051,.042,.043),(4206,.019,.03)]:
                tone(hit,hz*scale,amp,decay,.013,.0007,side,.16)
            breath(hit,.083,.088,3571,.92,.06,side)
            breath(hit+.31,.147,.045,238,.74,.064,side)
            tone(hit+2.4,1567*scale,.049,.14,.035,.001,side,.23)
            n=hit*FRAME
            t=np.arange(len(buf)-n)/RATE
            src[n:]*=(1.-.42*np.exp(-t/.117))[:,None]
            if i==2:
                swipe(118,13,.32,.19,1.66)
                tone(hit+.1,82,.17,.105,.45,.0014)
        mixed=.92*np.tanh(buf*1.29+src*1.066)
        mixed[-4800:]*=np.linspace(1,0,4800)[:,None]
        raw=save(ROOT/'Captures'/f'parry_{links}.wav',mixed)
        (ROOT/'Studio/sound'/f'parry_{links}.pcm').write_bytes(raw)
        print('guard',links,'peak',round(np.abs(mixed).max(),3))
