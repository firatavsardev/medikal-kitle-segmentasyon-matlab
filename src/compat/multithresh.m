function thresh = multithresh(A, N)
% MULTITHRESH Cok seviyeli Otsu esikleme (MATLAB Image Processing Toolbox uyumlu).
%
%   thresh = multithresh(A, N)
%
%   Otsu (1979) siniflar arasi varyans maksimizasyonunu N = 1 veya N = 2
%   esik icin 256 kutulu histogram uzerinde tam olarak hesaplar.

if nargin < 2 || isempty(N)
    N = 1;
end

vals = double(A(:));
vals = vals(~isnan(vals));
if isempty(vals)
    thresh = zeros(1, N);
    return;
end

minV = min(vals);
maxV = max(vals);
if (maxV - minV) < 1e-12
    thresh = repmat(minV, 1, N);
    return;
end

nBins = 256;
normVals = (vals - minV) / (maxV - minV);
q = min(nBins, max(1, floor(normVals * (nBins - 1)) + 1));
counts = accumarray(q, 1, [nBins, 1]);
p = counts / sum(counts);

bins = (1:nBins)';
omega = cumsum(p);
mu    = cumsum(p .* bins);
muT   = mu(end);

if N == 1
    bestScore = -1;
    bestT = 128;
    for t = 1:(nBins - 1)
        w0 = omega(t);
        w1 = 1 - w0;
        if w0 > 1e-9 && w1 > 1e-9
            m0 = mu(t) / w0;
            m1 = (muT - mu(t)) / w1;
            score = w0 * w1 * (m0 - m1) ^ 2;
            if score > bestScore
                bestScore = score;
                bestT = t;
            end
        end
    end
    tBins = bestT;
elseif N == 2
    bestScore = -1;
    bestT1 = 85;
    bestT2 = 170;
    for t1 = 1:(nBins - 2)
        w0 = omega(t1);
        if w0 <= 1e-9
            continue;
        end
        m0 = mu(t1) / w0;
        t2Range = (t1 + 1):(nBins - 1);
        w1 = omega(t2Range) - w0;
        w2 = 1 - omega(t2Range);
        valid = (w1 > 1e-9) & (w2 > 1e-9);
        if ~any(valid)
            continue;
        end
        t2v = t2Range(valid);
        w1v = w1(valid);
        w2v = w2(valid);
        m1v = (mu(t2v) - mu(t1)) ./ w1v;
        m2v = (muT - mu(t2v)) ./ w2v;
        % Tam siniflar arasi varyans: sum_c w_c * (m_c - muT)^2
        scores = w0 * (m0 - muT) ^ 2 + w1v .* (m1v - muT) .^ 2 + w2v .* (m2v - muT) .^ 2;
        [mx, idx] = max(scores);
        if mx > bestScore
            bestScore = mx;
            bestT1 = t1;
            bestT2 = t2v(idx);
        end
    end
    tBins = [bestT1, bestT2];
else
    % N > 2 icin esit aralikli yedek (bu projede N=2 kullanilmaktadir)
    tBins = round(linspace(1, nBins, N + 2));
    tBins = tBins(2:(end - 1));
end

thresh = minV + ((tBins - 1) / (nBins - 1)) * (maxV - minV);
end
