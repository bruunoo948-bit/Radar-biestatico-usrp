%% Paso siguiente: Evolución de la diferencia de fase Δφ en los 5 segundos
clear; clc; 
load('captura_radar_5s.mat');

r1 = double(rx1_all) - mean(double(rx1_all));
r2 = double(rx2_all) - mean(double(rx2_all));

N = muestras_frame;
numBloques = floor(length(r1) / N);
t_eje = ((0:numBloques-1) * N) / fs;

delta_fase = zeros(numBloques, 1);

for b = 1:numBloques
    idx = (b-1)*N + (1:N);
    % Producto conjugado medio -> la fase es Δφ entre RX1 y RX2
    c = mean(r1(idx) .* conj(r2(idx)));
    delta_fase(b) = rad2deg(angle(c));
end

figure('Name', 'Diferencia de fase Δφ (5 segundos)', 'Color', 'w');
plot(t_eje, delta_fase, 'm', 'LineWidth', 1.5);
grid on;
xlabel('Tiempo (s)');
ylabel('Δφ (grados)');
title('Diferencia de fase Δφ entre RX1 y RX2 durante los 5 s');
ylim([-180 180]);