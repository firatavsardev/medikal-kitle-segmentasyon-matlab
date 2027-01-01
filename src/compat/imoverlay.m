function B = imoverlay(A, BW, color)
% IMOVERLAY Ikili maskeyi goruntu uzerine renkli olarak bindirir.
%
%   B = imoverlay(A, BW, color)

if nargin < 3 || isempty(color)
    color = [1, 1, 0];
end

if ischar(color)
    switch lower(color)
        case {'r', 'red'},     colorRgb = [1, 0, 0];
        case {'g', 'green'},   colorRgb = [0, 1, 0];
        case {'b', 'blue'},    colorRgb = [0, 0, 1];
        case {'c', 'cyan'},    colorRgb = [0, 1, 1];
        case {'m', 'magenta'}, colorRgb = [1, 0, 1];
        case {'y', 'yellow'},  colorRgb = [1, 1, 0];
        case {'w', 'white'},   colorRgb = [1, 1, 1];
        otherwise,             colorRgb = [1, 1, 0];
    end
else
    colorRgb = double(color(:)');
    if max(colorRgb) > 1
        colorRgb = colorRgb / 255;
    end
end

imgD = im2double(A);
if size(imgD, 3) == 1
    imgD = repmat(imgD, [1, 1, 3]);
end
imgU8 = uint8(round(min(max(imgD, 0), 1) * 255));
mask  = logical(BW);

cU8 = uint8(round(min(max(colorRgb, 0), 1) * 255));
for ch = 1:3
    plane = imgU8(:, :, ch);
    plane(mask) = cU8(ch);
    imgU8(:, :, ch) = plane;
end

B = imgU8;
end
