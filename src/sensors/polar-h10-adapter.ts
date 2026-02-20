import type { PolarH10Data, HRVMetrics } from '../types/biometric-data.js';

export class PolarH10Adapter {
  private device: any; // Bluetooth device
  private ecgCharacteristic: any;
  private rrIntervalBuffer: number[] = [];
  private onDataCallback?: (data: PolarH10Data) => void;

  async connect(deviceId?: string): Promise<void> {
    // Bluetooth connection to Polar H10
    // Using Web Bluetooth API or noble (Node.js)
    console.log('Connecting to Polar H10...');
    
    // In production, this would use:
    // - Web Bluetooth API (browser)
    // - noble library (Node.js)
    // - Polar SDK (native apps)
  }

  async startECGStream(callback: (data: PolarH10Data) => void): Promise<void> {
    this.onDataCallback = callback;
    
    // Subscribe to ECG characteristic (130Hz stream)
    // UUID: FB005C82-02E7-F387-1CAD-8ACD2D8DF0C8
    console.log('Starting ECG stream at 130Hz...');
  }

  async startRRIntervalStream(callback: (data: PolarH10Data) => void): Promise<void> {
    this.onDataCallback = callback;
    
    // Subscribe to R-R interval characteristic
    // UUID: FB005C81-02E7-F387-1CAD-8ACD2D8DF0C8
    console.log('Starting R-R interval stream...');
  }

  private handleECGData(rawData: Buffer): void {
    // Parse Polar H10 ECG data format
    const timestamp = new Date();
    const ecgSamples = this.parseECGSamples(rawData);
    
    // Extract R-R intervals from ECG
    const rrIntervals = this.detectRPeaks(ecgSamples);
    this.rrIntervalBuffer.push(...rrIntervals);
    
    // Calculate instantaneous heart rate
    const heartRate = rrIntervals.length > 0 
      ? 60000 / (rrIntervals.reduce((a, b) => a + b, 0) / rrIntervals.length)
      : 0;

    const data: PolarH10Data = {
      timestamp,
      heartRate,
      rrIntervals,
      ecgSamples,
      sampleRate: 130,
    };

    this.onDataCallback?.(data);
  }

  private parseECGSamples(buffer: Buffer): number[] {
    // Polar H10 ECG format: 14-bit signed integers
    const samples: number[] = [];
    for (let i = 0; i < buffer.length; i += 2) {
      const value = buffer.readInt16LE(i);
      samples.push(value);
    }
    return samples;
  }

  private detectRPeaks(ecgSamples: number[]): number[] {
    // Simple R-peak detection using Pan-Tompkins algorithm
    // In production, use a proper QRS detection library
    const rrIntervals: number[] = [];
    
    // Placeholder: detect peaks above threshold
    const threshold = Math.max(...ecgSamples) * 0.6;
    let lastPeakIndex = 0;
    
    for (let i = 1; i < ecgSamples.length - 1; i++) {
      if (ecgSamples[i] > threshold && 
          ecgSamples[i] > ecgSamples[i - 1] && 
          ecgSamples[i] > ecgSamples[i + 1]) {
        if (lastPeakIndex > 0) {
          const interval = ((i - lastPeakIndex) / 130) * 1000; // Convert to ms
          rrIntervals.push(interval);
        }
        lastPeakIndex = i;
      }
    }
    
    return rrIntervals;
  }

  computeHRV(windowSize: number = 60000): HRVMetrics {
    // Compute HRV metrics from R-R interval buffer
    const now = Date.now();
    const recentIntervals = this.rrIntervalBuffer.slice(-100); // Last 100 intervals
    
    if (recentIntervals.length < 10) {
      throw new Error('Insufficient R-R intervals for HRV calculation');
    }

    // Time-domain metrics
    const mean = recentIntervals.reduce((a, b) => a + b, 0) / recentIntervals.length;
    const sdnn = Math.sqrt(
      recentIntervals.reduce((sum, val) => sum + Math.pow(val - mean, 2), 0) / recentIntervals.length
    );

    const successiveDiffs = [];
    for (let i = 1; i < recentIntervals.length; i++) {
      successiveDiffs.push(recentIntervals[i] - recentIntervals[i - 1]);
    }
    
    const rmssd = Math.sqrt(
      successiveDiffs.reduce((sum, val) => sum + Math.pow(val, 2), 0) / successiveDiffs.length
    );

    const pnn50 = (successiveDiffs.filter(d => Math.abs(d) > 50).length / successiveDiffs.length) * 100;

    // Frequency-domain metrics (simplified)
    const { lfPower, hfPower } = this.computeFrequencyDomain(recentIntervals);
    const lfhfRatio = lfPower / hfPower;

    // Stress index (inverse of HRV)
    const stressIndex = Math.min(100, Math.max(0, 100 - (sdnn / 2)));

    // Autonomic balance
    const parasympatheticActivity = Math.min(1, hfPower / 1000);
    const sympatheticActivity = Math.min(1, lfPower / 1000);

    return {
      timestamp: new Date(),
      sdnn,
      rmssd,
      pnn50,
      lfPower,
      hfPower,
      lfhfRatio,
      stressIndex,
      parasympatheticActivity,
      sympatheticActivity,
    };
  }

  private computeFrequencyDomain(rrIntervals: number[]): { lfPower: number; hfPower: number } {
    // Simplified frequency domain analysis
    // In production, use FFT/Welch's method
    
    // LF: 0.04-0.15 Hz (sympathetic + parasympathetic)
    // HF: 0.15-0.4 Hz (parasympathetic, respiratory sinus arrhythmia)
    
    const variance = rrIntervals.reduce((sum, val, i, arr) => {
      const mean = arr.reduce((a, b) => a + b, 0) / arr.length;
      return sum + Math.pow(val - mean, 2);
    }, 0) / rrIntervals.length;

    // Rough approximation
    const lfPower = variance * 0.6;
    const hfPower = variance * 0.4;

    return { lfPower, hfPower };
  }

  async disconnect(): Promise<void> {
    console.log('Disconnecting from Polar H10...');
    this.rrIntervalBuffer = [];
  }
}
