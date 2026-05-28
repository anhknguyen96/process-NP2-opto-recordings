function [AlignedEvents] = AlignSynchPulses_OptoRecordings(Pulses_Rec, Fs_Rec,Pulses2Align, Fs2Align, Events2Align)
% use linear regression to get the best alignment of 2 clocks of different
% sampling rates, simultaneously recording the same synch pulses

% -------------------------------------------------------------------------
% Inputs:
% -------------------------------------------------------------------------
% Pulses_Rec:   Onset [in samples] of each synchronisation pulse in reference clock 1
% Fs_Rec:       sampling rate of reference clock 1
% Pulses2Align: Onset [in samples] of each synchronisation pulse in clock 2
% Fs_2Align:    sampling rate of clock 2
% Series2Align: Event timestamps recorded in clock 2, to be converted
%               into clock1 timing
% -------------------------------------------------------------------------

% 18.05.2022 Raphael Steinfeld


% -------------------------------------------------------------------------
% Convert all pulses in the reference clock time and align the first one
% -------------------------------------------------------------------------

Pulses2Align = Pulses2Align / Fs2Align * Fs_Rec;
AdjustmentValue = Pulses2Align(1);
Pulses2Align = Pulses2Align - AdjustmentValue + Pulses_Rec(1);

% -------------------------------------------------------------------------
% Fit GLM to scale PG time
% -------------------------------------------------------------------------

% Select a random trainin set, excluding teh fisrt 10 pulses (With PG these have sometimes weird delays due to strting of video compression)
Train = randperm(numel(Pulses2Align)-10)+10;                
Half = round(numel(Pulses2Align)/2);
Test = [1:10 Train(Half+1:end)];
Train = Train(1:Half);

% Arragne date in right format
if size(Pulses_Rec,2)~=1
 Pulses2Align = Pulses2Align';
 Pulses_Rec =Pulses_Rec';
end
Data = [Pulses2Align(Train), Pulses_Rec(Train)];
Data = array2table(Data,'VariableName',{'Signal2Align','Ephys_Signal'});

%fit the model
model = fitglm(Data,'ResponseVar','Ephys_Signal');
Adjusted_2Align = predict(model,Pulses2Align(Test));


% -------------------------------------------------------------------------
% Plot the alignment
% -------------------------------------------------------------------------

figure('Position', [680 488 1240 489],'Color', 'w')
subplot(1,2,1)
Col2 = linspecer(4);
Diffs = (Pulses2Align - Pulses_Rec)/Fs_Rec*1000;
plot(Diffs,'.','MarkerSize',15,'Color', Col2(1,:));
hold on
plot(Test,(Adjusted_2Align-Pulses_Rec(Test))/Fs_Rec*1000,'.','Color',Col2(4,:), 'MarkerSize',15);
xlabel('Pulse number')
ylabel('Time difference [ms]')
set(gca,'FontSize',18)
axis tight
box off
title('Time differences across clocks')
legend({'Clock 2 timestamps - Rec timestamps', 'Predicted rec times - Rec timestamp'}, 'Location', 'best', 'FontSize',16)
legend boxoff

% Zoom in
subplot(1,2,2)
plot(Test,(Adjusted_2Align-Pulses_Rec(Test)),'.','Color',Col2(4,:), 'MarkerSize',15);
xlabel('Pulse number')
ylabel('Time difference [samples]')
set(gca,'FontSize',18)
title('Residuals in samples')
axis tight
box off


% -------------------------------------------------------------------------
% Predict the recording sample of each camera frame and store that
% -------------------------------------------------------------------------

% Check how many event types there are
[TrialNo,TypeOfEvents] = size(Events2Align);
AlignedEvents = zeros(TrialNo,TypeOfEvents);

% for each one, predict the time in recording samples
for event = 1:TypeOfEvents
AlignedEvents(:,event) = predict(model,(Events2Align(:,event) / Fs2Align) * Fs_Rec - AdjustmentValue + Pulses_Rec(1));
end


clearvars -except AlignedEvents

   
end


