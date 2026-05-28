function  ax = AddShades2Plot(TimeWindows,Col2Use,Alpha)

ax = get(gca,'ylim');
NoOfWindows = numel(TimeWindows(:,1));
for i = 1:NoOfWindows
    area(TimeWindows(i,:),[ax(2) ax(2)],'FaceColor', Col2Use(i,:), 'FaceAlpha', Alpha(i), 'LineStyle', 'none')
end

if ax(1)<0
    for i = 1:NoOfWindows
        area(TimeWindows(i,:),[ax(1) ax(1)],'FaceColor', Col2Use(i,:), 'FaceAlpha', Alpha(i), 'LineStyle', 'none')
    end
end
ylim(ax)

end