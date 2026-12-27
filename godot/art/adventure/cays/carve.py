"""Small implicit carvings. One surface-net vertex per crossed grid cell."""
import numpy as np


def smooth_merge(a,b,width):
    t = np.maximum(width-np.abs(a-b),0)/width
    return np.minimum(a,b)-t*t*(width*.25)


def gouge(stone,cut,r):
    return -smooth_merge(-stone,cut,r)


def oval(x,y,z,dims,exponent=2):
    w,h,d=dims
    length=(np.abs(x/w)**exponent + np.abs(y/h)**exponent + np.abs(z/d)**exponent)**(1/exponent)
    return (length-1)*min(w,h,d)


def surface(field,lo,hi,step):
    axes=[np.arange(a,b+step,step) for a,b in zip(lo,hi)]
    values=field(*np.meshgrid(*axes,indexing="ij",sparse=True))
    inside=values<0
    shape=np.array(values.shape)-1
    index=np.full(shape,-1,int)
    count=np.zeros(shape,np.int16)
    corners=np.indices((2,2,2)).reshape(3,-1).T
    for corner in corners:
        key=tuple(slice(a,a+n) for a,n in zip(corner,shape))
        count+=inside[key]
    cells=np.argwhere((count>0)&(count<8))
    index[tuple(cells.T)]=np.arange(len(cells))
    points=np.zeros_like(cells,float)
    weight=np.zeros(len(cells))
    faces=[]
    axes=np.eye(3,dtype=int)
    for axis in range(3):
        dv=axes[axis]
        u,v=axes[(axis+1)%3],axes[(axis+2)%3]
        for offset in corners[corners[:,axis]==0]:
            a=cells+offset
            b=a+dv
            left,right=values[tuple(a.T)],values[tuple(b.T)]
            cross=(left<0)!=(right<0)
            t=left[cross]/(left[cross]-right[cross])
            points[cross]+=a[cross]+np.outer(t,dv)
            weight[cross]+=1
        # Connect the four cells that share each sign-changing edge.
        start=np.argwhere(np.diff(inside,axis=axis))
        q=np.stack([index[tuple((start+d).T)] for d in (-u-v,-v,0,-u)],-1)
        assert q.min()>=0, "carving crosses grid boundary"
        reverse=~inside[tuple(start.T)]
        q[reverse]=q[reverse,::-1]
        faces.extend([q[:,[0,1,2]],q[:,[0,2,3]]])
    vertices=lo + step*points/weight[:,None]
    faces=np.vstack(faces)
    # Relax lightly around rounded edges to suppress the sampling grid.
    neighbors=np.zeros_like(vertices)
    n=np.zeros(len(vertices))
    for i in range(3):
        np.add.at(neighbors,faces[:,i],vertices[faces[:,i-1]])
        np.add.at(n,faces[:,i],1)
    vertices+=.26*(neighbors/n[:,None]-vertices)
    return vertices,faces
