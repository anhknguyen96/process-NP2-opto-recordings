function [data] = Read_SingleChannel_BinFile(filename,NumChan,Chan2Read)

%%  calculate how many timepoints to extract
bytes       = get_file_size(filename);  % size in bytes of raw binary
nTimepoints = floor(bytes/NumChan/2);   % number of total timepoints

%%  Read data
fid = fopen(filename,'r');              % open file
fseek(fid,2*(Chan2Read-1),'bof');    % Go to first value of channel of interest
data = fread(fid,[1 nTimepoints],'*int16',2*(NumChan-1)); % extract the data
fclose(fid);
