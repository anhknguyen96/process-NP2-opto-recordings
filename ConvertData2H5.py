#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Convert all matlab datasets into readable HDF5 files.
Created on Mon Oct 23 11:14:14 2023

@author: raphael
"""

from pymatreader import read_mat
import pandas as pd


Path = '/Volumes/GoogleDrive/My Drive/Labor Organisation/PostDoc/ILD/Data/'

Mice = ['RCD101_DAY2']


for Mouse in Mice:
    Data = read_mat(Path+ Mouse +'/' + Mouse + '_PyConversion.mat')
    
        
    pd.DataFrame(Data['NeuronInfo'],columns = ['ShankNumber','Contamination',
                                       'MeanAutoCorr','Correlation_std',
                                       'MeanFR','SpikeWidth','Peak2Valley']).to_hdf(Path+Mouse+'/'+ Mouse, key='NeuronInfo',mode='w')
    

    pd.DataFrame(Data['Stimulation'],columns= ['SoundID','ABL','ILD',
                                           'F0','F1','F2','F3','F4','Mix',
                                           'Stimulation','Strength','SoundTime','Detected','LED_Time','LED_OffTime',
                                           'Raw_Sound_Time','Law_LED_Time','Raw_LED_OffTime']).to_hdf(Path+Mouse+'/'+ Mouse, key='Stimulation')
    if Mouse !=   'RCD104_DAY1':
        pd.DataFrame(Data['OF_data'],columns=['Time','ROI1','ROI2','ROI3']).to_hdf(Path+Mouse+'/'+ Mouse, key='OpticFlow')
    
        Matrix = Data['Av_Frame']
        pd.DataFrame(Matrix[:,:,0]).to_hdf(Path+Mouse+'/'+ Mouse, key='AverageFrame')
        pd.DataFrame(Matrix[:,:,1]).to_hdf(Path+Mouse+'/'+ Mouse, key='ROI1_Mask')
        pd.DataFrame(Matrix[:,:,2]).to_hdf(Path+Mouse+'/'+ Mouse, key='ROI2_Mask')
        pd.DataFrame(Matrix[:,:,3]).to_hdf(Path+Mouse+'/'+ Mouse, key='ROI3_Mask')
   
    
    del Data