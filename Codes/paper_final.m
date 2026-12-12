pkg load statistics; % Needed for fitcknn and fitcnb in Octave
pkg load image

function img = read_cmater_bmp(fname)
  fid = fopen(fname, "rb");
  if (fid < 0)
    error("Cannot open file: %s", fname);
  endif
  fseek(fid, 10, "bof"); offset = fread(fid, 1, "uint32");
  fseek(fid, 18, "bof"); w      = fread(fid, 1, "int32");
  fseek(fid, 22, "bof"); h      = fread(fid, 1, "int32");
  fseek(fid, 28, "bof"); bpp    = fread(fid, 1, "uint16");
  fseek(fid, offset, "bof");

  row_stride = floor((bpp * w + 31) / 32) * 4;
  raw = fread(fid, [row_stride, abs(h)], "uint8");
  fclose(fid);

  if (bpp == 24)
    rgb = reshape(raw(1:3*w, :), [3, w, abs(h)]);
    img = uint8(permute(rgb([3 2 1], :, :), [3, 2, 1]));
  elseif (bpp == 8)
    img = uint8(raw(1:w, :)');
  elseif (bpp == 1)
    bits = dec2bin(raw(:), 8) - '0';
    bits = reshape(bits', [row_stride * 8, abs(h)])';
    img = uint8(bits(:, 1:w) * 255);
  else
    error("Unsupported BPP (%d) in %s", bpp, fname);
  endif

  if (h > 0)
    img = flipud(img);
  endif
endfunction

datares = zeros(6000, 1);
experiment_result = zeros(6000, 1);

for thou = 0:5
  for loop = 0:9
    for i = 0:9
      for j = 0:9
        idx = thou*1000 + loop*100 + i*10 + j + 1;
        name = sprintf("CMATERdb_3.1.1/BengaliBMP/bn%05d.bmp", idx - 1);

        img = read_cmater_bmp(name);
        if (ndims(img) == 3)
          img = rgb2gray(img);
        endif

        feat = LBP(img, 1);
        if (idx == 1)
          lbpdataset = zeros(6000, numel(feat));
        endif

        lbpdataset(idx, :) = feat(:)';
        datares(idx, 1) = j;
      end
    end
  end
end


lbptrainset = zeros(5000, 900);
trainres = zeros(5000, 1);
lbptestset = zeros(1000, 900);
testres = zeros(1000, 1);
correct = 0; incorrect = 0;

% 6 Cross Fold Validation
for i = 1:1000:5001
    lbptestset = lbpdataset(i:i+999, :);
    testres = datares(i:i+999, :);
    if (i == 1)
        % train from 1001 to 6000 test from 1 to 1000
        lbptrainset = lbpdataset(1001:6000, :);
        trainres = datares(1001:6000, :);
    elseif (i == 5001)
        % train from 1 to 5000 test from 5001 to 6000
        lbptrainset = lbpdataset(1:5000, :);
        trainres = datares(1:5000, :);
    else
        % train from both sides of i and i+999
        lbptrainset(1:i-1, :) = lbpdataset(1:i-1, :);
        lbptrainset(i:5000, :) = lbpdataset(i+1000:6000, :);
        trainres(1:i-1, :) = datares(1:i-1, :);
        trainres(i:5000, :) = datares(i+1000:6000, :);
    end

    % Fast matrix-multiply Euclidean distance (5000 x 1000 instead of 5000 x 1000 x 900)
    dists = sum(lbptrainset.^2, 2) + sum(lbptestset.^2, 2)' - 2 * (lbptrainset * lbptestset');
    [~, idx] = sort(dists, 1, 'ascend');
    experiment_result(i:i+999, 1) = mode(trainres(idx(1:3, :)), 1)';
end

for i = 1:6000
    if (datares(i, 1) == experiment_result(i, 1))
        correct = correct + 1;
    else
        incorrect = incorrect + 1;
    end
end
disp(correct / 60);
beep;

