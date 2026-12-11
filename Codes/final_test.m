pkg load statistics; % Needed for fitcknn and fitcnb in Octave

trainset = zeros(5000, 1024*4);
testset  = zeros(1000, 1024*4);

trainres = zeros(5000, 1);
testres  = zeros(1000, 3);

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

for thou = 0:4
  for loop = 0:9
    for i = 0:9
      for j = 0:9
        idx = thou*1000 + loop*100 + i*10 + j + 1;
        name = sprintf("CMATERdb_3.1.1/BengaliBMP/bn%05d.bmp", idx - 1);
        img = read_cmater_bmp(name);
        trainset(idx, :) = LDP_Edit(img);
        trainres(idx, 1) = j;
      end
    end
  end
end

knn   = fitcknn(trainset, trainres);
naive = fitcnb(trainset, trainres);

for loop=0:9
    for i=0:9
        for j=0:9
            name = strcat('bn05',char(loop)+48);
            name = strcat(name,char(i)+48);
            name = strcat(name,char(j)+48);
            name = strcat('CMATERdb_3.1.1/BengaliBMP/',name);
            name = strcat(name, '.bmp');
            img = imread(char(name));
            testset(loop*100+i*10+j+1,:) = LDP_Edit(img);
            testres(loop*100+i*10+j+1, 1) = j;
        end
    end
end

testres(:,2) = predict(knn, testset);
testres(:,3) = predict(naive, trainset);

correct = 0;
incorrect = 0;
for i=1:1000
    if(testres(i,1)==testres(i,2))
        correct = correct + 1;
    else
        incorrect = incorrect + 1;
    end
end
disp('KNN Result');
disp(correct);
disp(incorrect);
for i=1:1000
    if(testres(i,1)==testres(i,3))
        correct = correct + 1;
    else
        incorrect = incorrect + 1;
    end
end
disp('Naive-Bayes Result');
disp(correct);
disp(incorrect);
