function [IMEC_pulses_cleaned, report, NI_pulses_cleaned] = clean_imec_pulses(IMEC_pulses, NI_pulses, IMEC_Fs, NI_Fs, tolerance_sec)
%CLEAN_IMEC_PULSES Align IMEC and NI pulse trains by removing extra pulses.
%
%   [IMEC_pulses_cleaned, report] = clean_imec_pulses(IMEC_pulses, NI_pulses,
%       IMEC_Fs, NI_Fs, tolerance_sec)
%
%   [IMEC_pulses_cleaned, report, NI_pulses_cleaned] = clean_imec_pulses(...)
%
%   The shorter pulse train is treated as the target count. If IMEC has more
%   pulses than NI, extra events are removed from IMEC. If NI has more pulses
%   than IMEC, extra events are removed from NI. The function walks through
%   inter-pulse intervals in seconds; at the first mismatch, it merges
%   consecutive intervals in the longer pulse train until they match the
%   current shorter-train interval, then removes the intervening pulses.

if nargin < 5 || isempty(tolerance_sec)
    tolerance_sec = 2e-4;
end

IMEC_pulses_cleaned = IMEC_pulses(:).';
NI_pulses_cleaned = NI_pulses(:).';

n_imec = numel(IMEC_pulses_cleaned);
n_ni = numel(NI_pulses_cleaned);

if n_imec > n_ni
    [IMEC_pulses_cleaned, report] = remove_extra_pulses( ...
        IMEC_pulses_cleaned, NI_pulses_cleaned, IMEC_Fs, NI_Fs, ...
        tolerance_sec, 'IMEC', 'NI');
elseif n_ni > n_imec
    [NI_pulses_cleaned, report] = remove_extra_pulses( ...
        NI_pulses_cleaned, IMEC_pulses_cleaned, NI_Fs, IMEC_Fs, ...
        tolerance_sec, 'NI', 'IMEC');
else
    interval_errors = abs(diff(double(IMEC_pulses_cleaned)) / IMEC_Fs - ...
        diff(double(NI_pulses_cleaned)) / NI_Fs);
    if any(interval_errors > tolerance_sec)
        [max_error, max_idx] = max(interval_errors);
        error('clean_imec_pulses:ValidationFailed', ...
            'Equal-count pulse trains fail tolerance at interval %d: max error %.9g s > %.9g s.', ...
            max_idx, max_error, tolerance_sec);
    end

    report = make_empty_report(tolerance_sec, n_imec, n_ni, n_imec, 'none', 'none', interval_errors);
end

report.original_imec_count = n_imec;
report.original_ni_count = n_ni;
report.cleaned_imec_count = numel(IMEC_pulses_cleaned);
report.cleaned_ni_count = numel(NI_pulses_cleaned);
report.target_count = min(n_imec, n_ni);

if numel(IMEC_pulses_cleaned) ~= numel(NI_pulses_cleaned)
    error('clean_imec_pulses:CountMismatch', ...
        'Cleaned counts differ: IMEC %d, NI %d.', ...
        numel(IMEC_pulses_cleaned), numel(NI_pulses_cleaned));
end
end

function [longer_cleaned, report] = remove_extra_pulses(longer_pulses, shorter_pulses, longer_Fs, shorter_Fs, tolerance_sec, longer_name, shorter_name)
longer_cleaned = longer_pulses(:).';
shorter_pulses = shorter_pulses(:).';
source_indices = 1:numel(longer_cleaned);

target_count = numel(shorter_pulses);
max_merge = max(1, numel(longer_cleaned) - target_count + 1);
removed_indices = [];
removed_values = [];
removed_blocks = struct('interval_index', {}, 'start_index', {}, ...
    'end_index', {}, 'count', {}, 'target_interval_sec', {}, ...
    'merged_longer_interval_sec', {});

i = 1;
while i <= numel(shorter_pulses) - 1 && i <= numel(longer_cleaned) - 1
    longer_interval = double(longer_cleaned(i + 1) - longer_cleaned(i)) / longer_Fs;
    shorter_interval = double(shorter_pulses(i + 1) - shorter_pulses(i)) / shorter_Fs;

    if abs(longer_interval - shorter_interval) <= tolerance_sec
        i = i + 1;
        continue;
    end

    found_removal = false;

    % Usual case: one or more extra pulses are between the current matched
    % longer-train pulse and the next shorter-train pulse.
    max_extra_here = min(max_merge, numel(longer_cleaned) - i - 1);
    for n_remove = 1:max_extra_here
        merged_interval = double(longer_cleaned(i + n_remove + 1) - longer_cleaned(i)) / longer_Fs;
        if abs(merged_interval - shorter_interval) <= tolerance_sec
            remove_idx = (i + 1):(i + n_remove);
            original_idx = source_indices(remove_idx);
            removed_indices = [removed_indices, original_idx]; %#ok<AGROW>
            removed_values = [removed_values, longer_cleaned(remove_idx)]; %#ok<AGROW>
            removed_blocks(end + 1) = struct( ... %#ok<AGROW>
                'interval_index', i, ...
                'start_index', original_idx(1), ...
                'end_index', original_idx(end), ...
                'count', n_remove, ...
                'target_interval_sec', shorter_interval, ...
                'merged_longer_interval_sec', merged_interval);
            longer_cleaned(remove_idx) = [];
            source_indices(remove_idx) = [];
            found_removal = true;
            break;
        end
    end

    % Edge case: an extra pulse appears before the first aligned pulse.
    if ~found_removal && i == 1 && numel(longer_cleaned) >= 3
        shifted_interval = double(longer_cleaned(3) - longer_cleaned(2)) / longer_Fs;
        if abs(shifted_interval - shorter_interval) <= tolerance_sec
            original_idx = source_indices(1);
            removed_indices = [removed_indices, original_idx]; %#ok<AGROW>
            removed_values = [removed_values, longer_cleaned(1)]; %#ok<AGROW>
            removed_blocks(end + 1) = struct( ... %#ok<AGROW>
                'interval_index', i, ...
                'start_index', original_idx, ...
                'end_index', original_idx, ...
                'count', 1, ...
                'target_interval_sec', shorter_interval, ...
                'merged_longer_interval_sec', shifted_interval);
            longer_cleaned(1) = [];
            source_indices(1) = [];
            found_removal = true;
        end
    end

    if ~found_removal
        error('clean_imec_pulses:UnresolvedMismatch', ...
            'Could not resolve mismatch at interval %d: %s %.9f s, %s %.9f s.', ...
            i, longer_name, longer_interval, shorter_name, shorter_interval);
    end
end

% If every shorter-train interval has matched and the longer train still has
% unmatched trailing pulses, remove only that validated tail.
if numel(longer_cleaned) > target_count
    tail_idx = (target_count + 1):numel(longer_cleaned);
    original_idx = source_indices(tail_idx);
    removed_indices = [removed_indices, original_idx]; %#ok<AGROW>
    removed_values = [removed_values, longer_cleaned(tail_idx)]; %#ok<AGROW>
    removed_blocks(end + 1) = struct( ... %#ok<AGROW>
        'interval_index', target_count, ...
        'start_index', original_idx(1), ...
        'end_index', original_idx(end), ...
        'count', numel(tail_idx), ...
        'target_interval_sec', NaN, ...
        'merged_longer_interval_sec', NaN);
    longer_cleaned(tail_idx) = [];
end

if numel(longer_cleaned) ~= target_count
    error('clean_imec_pulses:CountMismatch', ...
        'Cleaned %s pulse count is %d, expected %d.', ...
        longer_name, numel(longer_cleaned), target_count);
end

longer_intervals_cleaned = diff(double(longer_cleaned)) / longer_Fs;
shorter_intervals = diff(double(shorter_pulses)) / shorter_Fs;
interval_errors = abs(longer_intervals_cleaned - shorter_intervals);

if any(interval_errors > tolerance_sec)
    [max_error, max_idx] = max(interval_errors);
    error('clean_imec_pulses:ValidationFailed', ...
        'Cleaned intervals fail tolerance at interval %d: max error %.9g s > %.9g s.', ...
        max_idx, max_error, tolerance_sec);
end

report = make_empty_report(tolerance_sec, numel(longer_pulses), numel(shorter_pulses), ...
    target_count, longer_name, shorter_name, interval_errors);
report.removed_count = numel(removed_values);
report.removed_indices = removed_indices;
report.removed_values = removed_values;
report.removed_blocks = removed_blocks;
end

function report = make_empty_report(tolerance_sec, original_longer_count, original_shorter_count, target_count, removed_from, target_signal, interval_errors)
report = struct();
report.tolerance_sec = tolerance_sec;
report.original_longer_count = original_longer_count;
report.original_shorter_count = original_shorter_count;
report.target_count = target_count;
report.removed_from = removed_from;
report.target_signal = target_signal;
report.removed_count = 0;
report.removed_indices = [];
report.removed_values = [];
report.removed_blocks = struct('interval_index', {}, 'start_index', {}, ...
    'end_index', {}, 'count', {}, 'target_interval_sec', {}, ...
    'merged_longer_interval_sec', {});

if isempty(interval_errors)
    report.max_interval_error_sec = 0;
    report.median_interval_error_sec = 0;
else
    report.max_interval_error_sec = max(interval_errors);
    report.median_interval_error_sec = median(interval_errors);
end
end
