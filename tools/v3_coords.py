"""Transform City3D local east/south metres to the courier's rotated Web Mercator plane."""
import numpy as np
LAT=58.521
LON=31.275
def project(x,z):
    n=2**24
    u=(x/(111320*np.cos(np.deg2rad(LAT)))+LON+180)*n/360-9614*1024-1749
    v=(1-np.arcsinh(np.tan(np.deg2rad(LAT-z/111320)))/np.pi)*n/2-4888*1024-1709
    return (.315*u-.949*v)*.42,(.949*u+.315*v)*.42
