%% Cancelación de señal directa (Referencia: RX2 -> Limpiar: RX1)
clear; clc; close all;
load('captura_radar_5s_0_movimiento.mat');

% Quitamos DC offset y el arranque inicial (0.15 s)
inicio = round(0.15 * fs);
r1 = double(rx1_all(inicio:end)) - mean(double(rx1_all(inicio:end))); % Vigilancia (más débil)
r2 = double(rx2_all(inicio:end)) - mean(double(rx2_all(inicio:end))); % Referencia (más fuerte)

% Calculamos el factor complejo α que ajusta RX2 para cancelar la señal directa en RX1
alpha = (r2' * r1) / (r2' * r2);

% RESTA: Eliminamos de RX1 la copia directa que llega por RX2
r1_limpia = r1 - alpha * r2;

% Calculamos las potencias antes y después
p_antes   = 10*log10(mean(abs(r1).^2));
p_despues = 10*log10(mean(abs(r1_limpia).^2));
cancelacion_dB = p_antes - p_despues;

fprintf('Potencia RX1 ANTES de cancelar:   %.2f dBFS\n', p_antes);
fprintf('Potencia RX1 DESPUÉS de cancelar: %.2f dBFS\n', p_despues);
fprintf('>>> Señal directa eliminada:      %.2f dB <<<\n', cancelacion_dB);

%% Comparación visual del espectro (Antes vs Después)
N_fft = 8192;
w = hann(N_fft);
f_eje = linspace(-fs/2, fs/2, N_fft) / 1e3; % kHz

E_antes   = 20*log10(abs(fftshift(fft(r1(1:N_fft) .* w))) + 1e-12);
E_despues = 20*log10(abs(fftshift(fft(r1_limpia(1:N_fft) .* w))) + 1e-12);

figure('Name', 'Cancelación de señal directa (RX1 - α·RX2)', 'Color', 'w', 'Position', [120 100 950 500]);
plot(f_eje, E_antes, 'b', 'LineWidth', 1.1); hold on;
plot(f_eje, E_despues, 'r', 'LineWidth', 1.3);
grid on;
xlabel('Frecuencia (kHz)');
ylabel('Magnitud (dB)');
title(sprintf('Espectro de RX1: Antes vs Después de cancelar la señal directa (%.1f dB)', cancelacion_dB));
legend('RX1 original (con señal directa)', 'RX1 limpia (sin señal directa)', 'Location', 'best');
xlim([200 300]); % Zoom alrededor de los +250 kHz