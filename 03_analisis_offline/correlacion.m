%% Solo Correlación: RX1 vs TX, RX2 vs TX y RX2 vs RX1
clear; clc; close all;

load('captura_radar_5s.mat');

% Cogemos un bloque de la captura (el bloque central) y quitamos DC offset
N = muestras_frame;
idx_inicio = floor(length(rx1_all) / 2);
s1 = double(rx1_all(idx_inicio : idx_inicio + N - 1));
s2 = double(rx2_all(idx_inicio : idx_inicio + N - 1));
s1 = s1 - mean(s1);
s2 = s2 - mean(s2);

% Señal transmitida de referencia (misma longitud N)
t_ref = (0:N-1).' / fs;
txRef = complex(cos(2*pi*freq_tono*t_ref), sin(2*pi*freq_tono*t_ref));

% Calculamos las tres correlaciones cruzadas normalizadas (entre 0 y 1)
maxLag = 100;
[c_rx1_tx, lags] = xcorr(s1, txRef, maxLag, 'normalized');
[c_rx2_tx, ~]    = xcorr(s2, txRef, maxLag, 'normalized');
[c_rx2_rx1, ~]   = xcorr(s2, s1,    maxLag, 'normalized');

% Mostramos el parecido máximo (de 0 a 1) en consola
fprintf('=== PARECIDO MÁXIMO (0 = nada, 1 = idénticas) ===\n');
fprintf('RX1 vs TX:  %.4f\n', max(abs(c_rx1_tx)));
fprintf('RX2 vs TX:  %.4f\n', max(abs(c_rx2_tx)));
fprintf('RX2 vs RX1: %.4f\n', max(abs(c_rx2_rx1)));

% Gráficas
figure('Name', 'Comparación de Correlaciones (0 a 1)', 'Color', 'w', 'Position', [150 80 900 720]);

subplot(3,1,1);
plot(lags, abs(c_rx1_tx), 'b', 'LineWidth', 1.4);
grid on; ylim([0 1.05]); xlim([-maxLag maxLag]);
ylabel('|Correlación|');
title(sprintf('RX1 vs TX  (Máx: %.3f)', max(abs(c_rx1_tx))));

subplot(3,1,2);
plot(lags, abs(c_rx2_tx), 'r', 'LineWidth', 1.4);
grid on; ylim([0 1.05]); xlim([-maxLag maxLag]);
ylabel('|Correlación|');
title(sprintf('RX2 vs TX  (Máx: %.3f)', max(abs(c_rx2_tx))));

subplot(3,1,3);
plot(lags, abs(c_rx2_rx1), 'k', 'LineWidth', 1.4);
grid on; ylim([0 1.05]); xlim([-maxLag maxLag]);
xlabel('Retardo (muestras)');
ylabel('|Correlación|');
title(sprintf('RX2 vs RX1  (Máx: %.3f)', max(abs(c_rx2_rx1))));