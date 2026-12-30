%% Análisis conjunto: Potencia y Fase Δφ (sin picos del USB)
clear; clc; close all;
load('captura_radar_5s.mat');

r1 = double(rx1_all) - mean(double(rx1_all));
r2 = double(rx2_all) - mean(double(rx2_all));

N = muestras_frame;
numBloques = floor(length(r1) / N);
t_eje = ((0:numBloques-1) * N) / fs;

pot1_dB    = zeros(numBloques, 1);
pot2_dB    = zeros(numBloques, 1);
delta_fase = zeros(numBloques, 1);

for b = 1:numBloques
    idx = (b-1)*N + (1:N);
    s1 = r1(idx);
    s2 = r2(idx);
    
    % Potencia media en dBFS de cada antena
    pot1_dB(b) = 10*log10(mean(abs(s1).^2) + 1e-12);
    pot2_dB(b) = 10*log10(mean(abs(s2).^2) + 1e-12);
    
    % Diferencia de fase entre RX1 y RX2
    delta_fase(b) = rad2deg(angle(mean(s1 .* conj(s2))));
end

% Quitamos el arranque inicial (0 a 0.15 s) y suavizamos picos aislados del USB
inicio = find(t_eje > 0.15, 1);
t_limpio = t_eje(inicio:end);

p1_limpia = medfilt1(pot1_dB(inicio:end), 5);
p2_limpia = medfilt1(pot2_dB(inicio:end), 5);
df_limpia = medfilt1(unwrap(deg2rad(delta_fase(inicio:end))) * 180/pi, 5);
% Centramos la fase en 0° para ver mejor cuánto se mueve (Δφ relativa)
df_limpia = df_limpia - median(df_limpia);

%% Gráficas
figure('Name', 'Comparación Potencia vs Fase (5s)', 'Color', 'w', 'Position', [100 80 950 650]);

subplot(2,1,1);
plot(t_limpio, p1_limpia, 'b', 'LineWidth', 1.3); hold on;
plot(t_limpio, p2_limpia, 'r', 'LineWidth', 1.3);
grid on;
ylabel('Potencia (dBFS)');
title('Potencia recibida (RX1 azul vs RX2 rojo) - Sin picos USB');
legend('RX1', 'RX2', 'Location', 'best');

subplot(2,1,2);
plot(t_limpio, df_limpia, 'm', 'LineWidth', 1.5);
grid on;
xlabel('Tiempo (s)');
ylabel('Variación de fase (°)');
title('Variación de Δφ centrada en 0° (Sin saltos de ±180° ni picos USB)');