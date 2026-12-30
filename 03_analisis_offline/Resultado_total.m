%% Cancelación de señal directa + Espectro + Espectrograma Doppler limpio
clear; clc;
load('captura_radar_5s.mat');

% Quitamos DC offset y arranque inicial (0.15 s)
inicio = round(0.15 * fs);
r1 = double(rx1_all(inicio:end)) - mean(double(rx1_all(inicio:end))); % RF0: Vigilancia
r2 = double(rx2_all(inicio:end)) - mean(double(rx2_all(inicio:end))); % RF1: Referencia

% 1. Cancelación de la señal directa
alpha = (r2' * r1) / (r2' * r2);
r1_limpia = r1 - alpha * r2;

p_antes   = 10*log10(mean(abs(r1).^2));
p_despues = 10*log10(mean(abs(r1_limpia).^2));
cancelacion_dB = p_antes - p_despues;

fprintf('Cancelación media conseguida: %.2f dB\n', cancelacion_dB);

% 2. Espectro (arriba)
N_fft = 8192;
w = hann(N_fft);
f_eje = linspace(-fs/2, fs/2, N_fft) / 1e3; % kHz
E_antes   = 20*log10(abs(fftshift(fft(r1(1:N_fft) .* w))) + 1e-12);
E_despues = 20*log10(abs(fftshift(fft(r1_limpia(1:N_fft) .* w))) + 1e-12);

% 3. Espectrograma Doppler de RX1 limpia (abajo)
t = (0:length(r1_limpia)-1).' / fs;
r1_base = r1_limpia .* exp(-1j * 2 * pi * freq_tono * t);
factor_dec = 1000;
fs_d = fs / factor_dec;
r1_d = resample(r1_base, 1, factor_dec);

[S, f, ts] = spectrogram(r1_d, hann(256), 240, 1024, fs_d, 'centered');
S_dB = 20*log10(abs(S) + 1e-12);
S_dB = S_dB - max(S_dB(:));

%% Gráfica combinada
figure('Name', 'Resultado completo tras cancelación', 'Color', 'w', 'Position', [100 60 950 720]);

subplot(2,1,1);
plot(f_eje, E_antes, 'b', 'LineWidth', 1.1); hold on;
plot(f_eje, E_despues, 'r', 'LineWidth', 1.3);
grid on;
xlabel('Frecuencia (kHz)');
ylabel('Magnitud (dB)');
title(sprintf('Espectro de RX1 (RF0): Antes vs Después (%.1f dB)', cancelacion_dB));
legend('RX1 original', 'RX1 limpia', 'Location', 'best');
xlim([200 300]);

subplot(2,1,2);
imagesc(ts + 0.15, f, S_dB);
axis xy;
colormap jet;
colorbar;
caxis([-40 0]);
ylim([-100 100]);
xlabel('Tiempo (s)');
ylabel('Desplazamiento Doppler (Hz)');
title('Espectrograma Doppler de RX1 limpia (0 Hz = tono de +250 kHz)');