function h = file_sha256(f)
%FILE_SHA256  SHA-256 of a file's bytes, as lower-case hex (MATLAB via Java, Octave via hash()).
fid = fopen(f, 'r'); if fid < 0, error('file_sha256:open', 'Cannot open %s', f); end
b = fread(fid, Inf, '*uint8'); fclose(fid);
if exist('OCTAVE_VERSION', 'builtin')
    h = hash('sha256', char(b(:)'));
else
    md = java.security.MessageDigest.getInstance('SHA-256');
    d = typecast(md.digest(b(:)), 'uint8');
    h = lower(reshape(dec2hex(d, 2)', 1, []));
end
end
