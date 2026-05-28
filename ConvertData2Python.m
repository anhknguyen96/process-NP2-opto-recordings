
clear
close all
clc

Mice = {'RCD101_DAY2'};


for Mouse = 1:numel(Mice)
    
    MouseName = Mice{Mouse};
    Path = ['/Volumes/GoogleDrive/My Drive/Labor Organisation/PostDoc/ILD/Data/' MouseName filesep];
    
    
    load([Path MouseName '.mat']);
    
    
    Stimulation = table2array(RecordingInfo.Stimulation);
    NeuronInfo = table2array(RecordingInfo.Neurons(:,2:end));
    OF_data = RecordingInfo.OF.data.TimeScale;
    Data = RecordingInfo.OF.data.of_roi_save;
    if size(Data,2) == 2
        Data(:,3) = NaN;
    end
    if numel(Data(:,1))<numel(OF_data)
        disp([num2str(numel(OF_data)- numel(Data(:,1))) ' frames less in timestamps.'])
        OF_data = [OF_data(numel(Data(:,1))), Data];
    elseif numel(Data(:,1))>numel(OF_data)
        disp([num2str(numel(Data(:,1))-numel(OF_data)) ' frames more in timestamps.'])
        OF_data = [OF_data, Data(1:numel(OF_data),:)];
    else
        OF_data = [OF_data, Data];
    end
    
    
    Frame = RecordingInfo.OF.params.frame_average;
    ROI = double(RecordingInfo.OF.params.bw_roi);
    Av_Frame(:,:,1) = Frame;
    if size(ROI,3)==2
        ROI(:,:,3)= NaN;
        disp([MouseName ' needs wheel movement in OF'])
    end
    Av_Frame(:,:,2:4) = ROI;
    clear ROI Frame
    
    
    
    save([Path MouseName '_PyConversion'],'Stimulation','NeuronInfo','OF_data','Av_Frame')
    
    clearvars -except Mice
end
