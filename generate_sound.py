import wave
import struct
import math

def generate_tone(frequency, duration, sample_rate=44100, volume=0.5, fade_out=True):
    num_samples = int(sample_rate * duration)
    samples = []
    
    for i in range(num_samples):
        t = float(i) / sample_rate
        # Simple sine wave
        sample = math.sin(2 * math.pi * frequency * t)
        
        # Add harmonics for a "chime" or "bell" sound
        sample += 0.5 * math.sin(2 * math.pi * frequency * 2 * t)
        sample += 0.25 * math.sin(2 * math.pi * frequency * 3 * t)
        sample += 0.125 * math.sin(2 * math.pi * frequency * 4 * t)
        
        # Normalize
        sample /= 1.875
        
        # Envelope: immediate attack, exponential decay
        decay = math.exp(-3 * t / duration)
        sample *= decay
        
        # Master volume
        sample *= volume
        
        # Fade out to prevent click at the end
        if fade_out and i > num_samples - 1000:
            sample *= (num_samples - i) / 1000.0
            
        samples.append(sample)
    
    return samples

def save_wav(filename, samples, sample_rate=44100):
    with wave.open(filename, 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sample_rate)
        
        for sample in samples:
            # Convert float [-1.0, 1.0] to 16-bit PCM
            value = int(sample * 32767.0)
            value = max(-32768, min(32767, value))
            data = struct.pack('<h', value)
            w.writeframesraw(data)

if __name__ == '__main__':
    # Generate a soft repeating chime (e.g. C5 - E5 - G5)
    sr = 44100
    all_samples = []
    
    # Note sequence
    notes = [
        (523.25, 0.4), # C5
        (659.25, 0.4), # E5
        (783.99, 1.2), # G5
    ]
    
    for freq, duration in notes:
        tone = generate_tone(freq, duration, sr, volume=0.6)
        all_samples.extend(tone)
        
    save_wav('tranquil.wav', all_samples, sr)
    print("Saved tranquil.wav")
