/////////////////
// simGIXS-D

// simulation of GISAXS images
// author: Detlef Smilgies    nov-2026

// lattice parameters based on CIF
// intensity of hkl reflections calculated by CCDC Mercury
// - recommended angle range: 0-40deg at lambda=1.24 A

// limitations for now:
// - direct beam scattering only (no double vision)
// - only right half of detector simulated
// - fixed spot shape:
//   - for Pilatus 200k (172 um pixel): use M=N=500,  m0=n0=100, var=10, w=20
//   - for Eiger 1M (75um pixel):       use M=N=1000, m0=n0=100, var=30, w=30 

// input parameter menu presets

header = "simGIXS params";
// input files
label  =  ["CIF name"; "hkl file (auto/name)"];
value  =  ["POPOP.cif";"auto"];
// H,K,L and s-factor
label = [label; "H";"K";"L";"s_fac"];
value = [value; "1";"0";"2";"1"];
// beam and detector parameters
label = [label; "lambda (nm)";"L_SD (mm)]";"detector (Pilatus 200K/Eiger 1M)"];
value = [value; "0.124";      "170";       "Pilatus 200k"];
// plot parameters
label = [label;"threshold";"background";"direct beam";"output (y/n)"];
value = [value;"1e4";      "100";       "1e6";        "n"];

// create plot window
f = scf(3);
f.figure_name = "simGIXS  by Detlef Smilgies  Dec/2026"
f.color_map = jet(128);
a = gca();
a.isoview = "on";

////////////
// MAIN LOOP
//
run = %t;
while run

    // input parameters
    buffer = x_mdialog(header,label,value); 

    if buffer == [] then
        run = %f;
        disp("exit script");
        break;
    else
        // update menu
        value = buffer;

        ////////////////
        // evaluate menu
        //
        // CIF file for lattice params
        cif = value(1);
        // hkl file for spot intensities (CCDC Mercury)
        hkl_file = value(2);
        if hkl_file=="auto" then
            hkl_file = part(cif,1:$-4) + ".hkl"
        end
        // growth plane indices
        H = evstr(value(3));
        K = evstr(value(4));
        L = evstr(value(5));
        // swelling / shrinking
        s_fac = evstr(value(6));
        // x-ray wavelength
        lambda = evstr(value(7));
        // sample-detector distance
        lsd = evstr(value(8));
        // angles
        // - alfi is assumed to be fixed at alfcs(Si,glass) scaled with x-ray energy 
        // - alfcf not used
        // - alfcs not used

        // detector type
        // parameter combinations for specific detectors/beamlines
        detector = value(9);
        select detector
        case "Pilatus 200k"
            x0 = 50;
            z0 = 50;
            M = 500;
            N = 500;
            pix = 0.172;
            var = 10;
            w = 20;
        case "Eiger 1M"
            x0 = 100;
            z0 = 100;
            M = 1000
            N = 1000
            pix = 0.075;
            var = 50;
            w = 50;
        end
        
        // threshold: only peaks with I > Imac/fac
        fac = evstr(value(10));
        // background: mean and variance of Poisson noise
        mu = evstr(value(11));
        // direct beam intensity
        beam = evstr(value(12));
        // to save or not to save
        output = value(13);
    end


    // static parameters

    // Poisson random numbers for background
    // - area extended by 100 to avoid writing out of bounds
    mat = grand(M+100,N+100,"poi",mu);

    // spot size (tested: var/w = 50/50, 30/30, 10/20)
    // - standard Gaussian for spot shape
    Gauss = zeros(2*w,2*w);
    for i=1:2*w
        for k=1:2*w
            Gauss(i,k) = exp(-0.5* ((i-w)^2+(k-w)^2)/var);
        end
    end

    // for now angles will stay fixed at alfi=alfcs, but will be scaled with regard to lambda
    alfi  = 0.17 * (lambda/0.124) * %pi/180;
    alfcf = 0.12 * (lambda/0.124) * %pi/180;
    alfcs = 0.17 * (lambda/0.124) * %pi/180;

    // lattice
    fd = mopen(cif);
    txt = mgetl(fd);
    mclose(fd);

    // lattice parameters
    // - includes cases with error estimate, e.g. 12.23(7)
    line=grep(txt,"_cell_length_a");
    aux = tokens(txt(line))(2);
    a = evstr(strsplit(aux,"(")(1));

    line=grep(txt,"_cell_length_b");
    aux = tokens(txt(line))(2);
    b = evstr(strsplit(aux,"(")(1));

    line=grep(txt,"_cell_length_c");
    aux = tokens(txt(line))(2);
    c = evstr(strsplit(aux,"(")(1));

    line=grep(txt,"_cell_angle_alpha");
    aux = tokens(txt(line))(2);
    alf = evstr(strsplit(aux,"(")(1));

    line=grep(txt,"_cell_angle_beta");
    aux = tokens(txt(line))(2);
    bet = evstr(strsplit(aux,"(")(1));

    line=grep(txt,"_cell_angle_gamma");
    aux = tokens(txt(line))(2);
    gam = evstr(strsplit(aux,"(")(1));

    // conversion to nm and rad
    a = a/10;
    b = b/10;
    c = c/10;
    alf = alf * %pi/180;
    bet = bet * %pi/180;
    gam = gam * %pi/180;


    // extract hkl and FF
    [hkldat,txt] = fscanfMat(hkl_file);
    FF = hkldat(:,5);
    mult = hkldat(:,6);
    I = FF .* mult;

    // setting a threshold for I
    threshold = max(I)/fac;
    check = find(I > threshold);
    hkl = hkldat(check,1:3);
    I = hkldat(check,5);

    // matrix of Friedel pairs
    hklI = [hkl, I; -hkl, I];
    // parts
    hh = hklI(:,1);
    kk = hklI(:,2);
    ll = hklI(:,3);
    II = hklI(:,4);

    // reciprocal lattice vectors in surface frame

    // volume of the unit cell and reciprocal lattice parameters (Authier)
    V = a*b*c*sqrt(1+2*cos(alf)*cos(bet)*cos(gam)-cos(alf)^2-cos(bet)^2-cos(gam)^2);
    // lengths
    as = 2*%pi*b*c*sin(alf)/V;
    bs = 2*%pi*a*c*sin(bet)/V;
    cs = 2*%pi*a*b*sin(gam)/V;
    // angles
    alfs = acos((cos(bet)*cos(gam)-cos(alf))/abs(sin(bet)*sin(gam)));
    bets = acos((cos(gam)*cos(alf)-cos(bet))/abs(sin(gam)*sin(alf)));
    gams = acos((cos(alf)*cos(bet)-cos(gam))/abs(sin(alf)*sin(bet)));
    // reciprocal lattice vectors (Busing & Levy)
    As = [as;0;0];
    Bs = [bs*cos(gams);bs*sin(gams);0];
    Cs = [cs*cos(bets);-cs*sin(bets)*cos(alf);2*%pi/c];
    // indices and G vector of growth plane
    G = H*As+K*Bs+L*Cs;
    // rotate reciprocal lattice to make G parallel to surface normal (Smilgies & Blasini)
    // - phi: rotate G around z-axis so that G -> (x;0;z)
    // - chi: rotate G around y-axis so that G -> (0;0;z)
    phi = -atan(G(2),G(1));
    chi = -acos(G(3)/norm(G));
    R1 = [cos(phi) -sin(phi) 0; sin(phi) cos(phi) 0; 0 0 1];
    R2 = [cos(chi) 0 sin(chi);0 1 0;-sin(chi) 0 cos(chi)];    
    R  = R2*R1;
    // shrinkage factor s_fac and shrink matrix S
    // used for uniaxial swelling (s_facf>1) or shrinking (s_fac<1)
    S = eye(3,3);    
    S(3,3) = 1/s_fac;    // S matrix in reciprocal space    
    // final reciprocal lattice vectors in surface reference frame
    SRAs = S*R*As;
    SRBs = S*R*Bs;
    SRCs = S*R*Cs;

    // q-vectors
    qx = hh*SRAs(1) + kk*SRBs(1) + ll*SRCs(1);
    qy = hh*SRAs(2) + kk*SRBs(2) + ll*SRCs(2);
    Q = sqrt(qx .^ 2 + qy .^ 2);
    qz = hh*SRAs(3) + kk*SRBs(3) + ll*SRCs(3);

    // wavevector
    k0 = 2*%pi / lambda;

    // scattering
    // - refraction entering the film
    alfi2 = real(sqrt(sin(alfi)^2 - sin(alfcf)^2));
    // - scattering inside film
    betf2 = real(asin(qz/k0 - sin(alfi2))); // "double vision"
    // - refracted beam when exiting film
    betf  = real(asin(sqrt(sin(betf2) .^ 2 + sin(alfcf)^2)));
        
    // in-plane scattering angle inside film
    theta2 = asin(Q / (2*k0));    // in=plane Bragg angle of rod
    psi2   = acos((cos(alfi2)^2 + cos(betf2) .^ 2 - 4*sin(theta2) .^2) ./ (2*cos(alfi2) * cos(betf2)));
    psi = real(psi2);

    ///////////////////////////////////////////////////////////////////////////
    // transform to diffractometer angles and detector pixels

    // small angle approx
    nu  = psi;
    del = betf + alfi * cos(psi);

    // Lorentz polarization factor for 2D powder
    // - proper reflections (for psi > 1deg; tbd: missing wedge)
    proper = find(abs(psi) > 1 * %pi/180);
    // - Lorentz 
    Lor = 1 ./ (cos(alfi) * sin(psi(proper)) .* cos(betf(proper)));
    // - polarization
    //   - Zhang Jiang, equivalent to Smilgies
    pol = (1 - (sin(psi(proper)) .* cos(betf(proper))) .^ 2);
    //   - Smilgies correction factors for horizontal scattering geometry/ tbd: pseudo-psi-axis
    // pol = (cos(betf(proper)) .* sin(psi(proper))) .^ 2 + (cos(betf(proper))) .^ 2
    //   - Yager
    // pol = tbdm0=100;
    LP = pol .* Lor;
    // - powder (?)
    // tbd

    // diffuse reflections: polarization is 1, Lorentz is about 1/sin(betf), mosaic is ignored
    diffuse = find(abs(psi) <= 1 * %pi/180);
    LPdiffuse = 1 ./ sin(betf(diffuse));

    // apply correction factors
    // - proper GI reflections
    II(proper) = II(proper) .* LP;
    // - diffuse reflections
    II(diffuse) = II(diffuse) .* LPdiffuse;

    // detector positions
    dist_pix = lsd / pix;
    z = z0 + dist_pix * (tan(del) ./ cos(nu));  // raw image
    // xL = x0 - dist_pix*tan(nu);      // left of beamstop
    xR = x0 + dist_pix*tan(nu);         // right of beamstop

    // captured spots (limited to Q = qxy >= 0)
    // Z = [z; z];
    // X = [xL; xR];
    // I = [II; II];
    Z = z;
    X = xR;
    I = II;

    // limits - list of captured reflections on detector
    check = find(Z >= z0  &  Z < N  &  X >= x0  &  X < M)
    XXX = X(check);
    ZZZ = Z(check);
    III = I(check);

    // plotting spots
    for l=1:length(XXX);
        m0 = round(XXX(l));
        n0 = round(ZZZ(l));
        I0 = round(III(l));
        mat(m0-w:m0+w-1,n0-w:n0+w-1) = mat(m0-w:m0+w-1,n0-w:n0+w-1) + I0 * Gauss;
    end

    // plot direct beam position
    m0=x0;
    n0=z0;
    // beam=1e6;
    mat(m0-w:m0+w-1,n0-w:n0+w-1) = mat(m0-w:m0+w-1,n0-w:n0+w-1) + beam * Gauss;

    // plot
    logmat = log10(max(1,mat));
    // avoid writing out-of-range: make matrix larger (1100 x 1100), 
    // but only show (1000 x 1000) with ZERO at 100,100 and spot size of 90 pixels
    grayplot(1:M,1:N,logmat(1:M,1:N));
    title(hkl_file + "   lambda = " + string(lambda) + "   HKL = " + string(H) + string(K) + string(L));

    // write output to mtx file
    // inhouse binary format >>> detector type "matrix"
    if output == "y" then
        outfile = part(hkl_file,1:$-4)+".mtx";
        fd=mopen(outfile,"wb");
        [M N]=size(mat);
        mput(M,"i");
        mput(N,"i");
        mput(mat,"i");
        mclose(fd);
    end
end
