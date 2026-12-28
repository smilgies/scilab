# simGIXS - simulation of GIWAXS images

### software
simGIXS was written for scilab-2027.0.0 which is available for free at scilab.org

### application examples
simGIXS is preset to generate the scattering image for a POPOP(102) molecular film. The associated files POPOP.cif and POPOP.hkl are also in this folder.
By clicking "ok" the simulated GIEAXS image is generated. A second example for C8-BTBT is also provided.

You can modify (HKL), the x-ray wavelength, the sample-detector distance, ... and see how the image changes
Click "cancel" or close the input window to end the program. The file simGIXS examples.pdf shows the input menu and what the images should look like.
Further detail can be found in the reference below.

### basic steps for simulating a new structure

1. find a CIF file of the molecule to simulate
2. calculate an hkl file of the diffraction intensities with CCDC Mercury
3. specify CIF and hkl file
4. choose a growth plane (HKL) for the molecular film
5. choose a detector (Pilatus 200k as used at D-line, Eiger 1M as used at RUCSAXS)

You can modify (HKL), the x-ray wavelength, the sample-detector distance, ... and see how the image changes
Click "cancel" or close the input window to end the program.

Application examples are shown in simGIXS examples.pdf

### Introducing a new detector

The looks of the image are dependend on the detector size (M,N), the pixel size (pix), and the parameters of the Gaussian spot (var for the variamce, w for the area over which the Gaussian is calculated, typically 2*var. The spot size stays fixed and does not vary with the sample-detector distance.

The calculation requires that there is a clean side area given by 0 < x0,z0 and M,N < M+100,N+100 so make sure that w<x0,z0 and w<100. This "safe zone" prevents a lot of checking whether the Gaussian spot is within the plotting area, and thus is speeding up the image synthesis.

### Reference

Please cite my preprint https://chemrxiv.org/doi/full/10.26434/chemrxiv.15013849/v1, if you make use of this work. The associated paper is currently under review.


