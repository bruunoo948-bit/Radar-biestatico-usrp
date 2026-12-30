%% Siguiente paso: Espectrograma (Efecto Doppler) alrededor de +250 kHz
clear; clc; close all;
load('captura_radar_5s.mat');

% Trabajamos con RX2 (la que tiene mayor SNR) y quitamos DC offset
r2 = double(rx2_all) - mean(double(rx2_all));

% Quitamos los primeros 0.15 s de arranque del USRP
inicio = round(0.15 * fs);
r2 = r2(inicio:end);

% Desplazamos el tono de +250 kHz a 0 Hz para ver cómodamente el Doppler en Hz
t = (0:length(r2)-1).' / fs;
r2_base = r2 .* exp(-1j * 2 * pi * freq_tono * t);

% Decimamos para hacer zoom en la zona de movimiento (de ±200 Hz)
factor_dec = 1000;                  % 2 MSps / 1000 = 2 kSps -> rango ±1000 Hz
fs_d = fs / factor_dec;
r2_d = resample(r2_base, 1, factor_dec);

% Espectrograma (Short-Time Fourier Transform)
ventana = 256;
solape  = 240;
nfft    = 1024;
[S, f, ts] = spectrogram(r2_d, hann(ventana), solape, nfft, fs_d, 'centered');

S_dB = 20*log10(abs(S) + 1e-12);
% Normalizamos el máximo a 0 dB para que el contraste sea claro
S_dB = S_dB - max(S_dB(:));

%% Gráfica
figure('Name', 'Espectrograma Micro-Doppler (RX2)', 'Color', 'w', 'Position', [120 100 950 520]);
imagesc(ts + 0.15, f, S_dB);
axis xy;
colormap jet;
colorbar;
caxis([-50 0]);          % Ajusta el contraste si ves mucho fondo
ylim([-100 100]);        % Zoom a ±100 Hz alrededor del tono
xlabel('Tiempo (s)');
ylabel('Desplazamiento Doppler (Hz)');
title('Espectrograma Doppler en RX2 (0 Hz = tono fijo de +250 kHz)');