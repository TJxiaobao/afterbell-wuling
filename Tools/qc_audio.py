from pathlib import Path
import wave
import numpy as np
def read(name):
 with wave.open(str(Path('AfterBell/sfx')/(name+'.wav'))) as w:
  assert w.getframerate()==44100 and w.getsampwidth()==2
  return np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,w.getnchannels()).astype(float)/32768
for name,secs in zip(['menu','explore','suspense','chase'],[52,64,36,30]):
 arr=read('bgm_'+name)
 assert arr.shape==(secs*44100,2) and np.max(abs(arr))<.99
 assert np.max(abs(arr[0]-arr[-1]))<.04 and np.std(arr[:,0]-arr[:,1])>.003
 print(name,secs,'sec stereo, seam',np.max(abs(arr[0]-arr[-1])))
 if name=='explore':
  fft=abs(np.fft.rfft(arr[:,0]))
  for hz in [29.,43.5]:assert fft[round(secs*hz)]>fft.max()*.3
for i,f in enumerate([261.63,293.66,329.63,349.23,392.,440.,493.88,523.25],1):
 arr=read('piano_note_'+str(i))
 strongest=np.argmax(abs(np.fft.rfft(arr[:,0])))*44100/len(arr)
 assert abs(strongest-f)<3,(i,strongest)
 print('key',i,'peak',round(strongest,2),'Hz')
for name in ['glass_crunch','bone_sprain','talisman_burn','faucet_blood','music_box_lullaby','radio_tune_static','ghost_hum_tail','blink_glitch','radio_voice_994','spot','interference','weep']:
 arr=read(name)
 assert np.max(abs(arr))<.99 and np.std(arr)>.001
print('AUDIO ASSETS PASS')
