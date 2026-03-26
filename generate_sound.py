import wave, struct, math

sample_rate = 44100.0
duration = 1.0
file_name = r'd:\\flutter\\Apps\\flutter_application_1\\android\\app\\src\\main\\res\\raw\\professional.wav'

try:
    wavef = wave.open(file_name, 'w')
    wavef.setnchannels(1) # mono
    wavef.setsampwidth(2) 
    wavef.setframerate(sample_rate)

    f1 = 783.99 # G5
    f2 = 1046.50 # C6

    for i in range(int(duration * sample_rate)):
        t = float(i) / sample_rate
        
        v1 = 0.0
        if 0 < t < 0.4:
            env = math.exp(-t * 12)
            v1 = (math.sin(2.0 * math.pi * f1 * t) + 0.3*math.sin(4.0 * math.pi * f1 * t)) * env
            
        v2 = 0.0
        if 0.15 < t < 0.8:
            env2 = math.exp(-(t-0.15) * 10)
            v2 = (math.sin(2.0 * math.pi * f2 * t) + 0.3*math.sin(4.0 * math.pi * f2 * t)) * env2

        value = (v1 + v2) * 0.3 # Volume
        
        audio = int(value * 32767.0)
        # clamp
        audio = max(-32768, min(32767, audio))
        wavef.writeframesraw(struct.pack('<h', audio))

    wavef.close()
    print("generated")
except Exception as e:
    print(e)
