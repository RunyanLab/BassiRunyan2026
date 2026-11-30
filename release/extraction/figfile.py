"""Read the plotted data out of MATLAB .fig files (they are MAT files): images, lines, xlines, rectangles, text."""
import numpy as np, scipy.io as sio

def _props(c):
    return c.properties if hasattr(c, 'properties') else None

def read_fig(fn):
    h = sio.loadmat(fn, squeeze_me=True, struct_as_record=False)
    root = h['hgS_070000']
    axes = []
    def visit(o, ax):
        for c in np.atleast_1d(getattr(o, 'children', [])):
            p = _props(c); t = c.type
            if t == 'axes':
                a = dict(pos=getattr(p, 'Position', None), xlim=getattr(p, 'XLim', None), ylim=getattr(p, 'YLim', None),
                         clim=getattr(p, 'CLim', None), images=[], lines=[], xlines=[], rects=[], texts=[], errorbars=[], bars=[], scatters=[], patches=[])
                axes.append(a); visit(c, a)
            elif ax is None:
                visit(c, None)
            elif t == 'image':
                ax['images'].append(dict(C=np.asarray(p.CData), X=getattr(p, 'XData', None), Y=getattr(p, 'YData', None)))
            elif t in ('graph2d.lineseries', 'line'):
                ax['lines'].append(dict(x=np.atleast_1d(getattr(p, 'XData', [])).astype(float), y=np.atleast_1d(getattr(p, 'YData', [])).astype(float),
                                        color=getattr(p, 'Color', None), lw=getattr(p, 'LineWidth', None), ls=getattr(p, 'LineStyle', None),
                                        name=getattr(p, 'DisplayName', None)))
            elif t == 'constantline':
                ax['xlines'].append(dict(value=getattr(p, 'Value', None), axis=getattr(p, 'InterceptAxis', 'x')))
            elif t == 'rectangle':
                ax['rects'].append(dict(pos=getattr(p, 'Position', None), color=getattr(p, 'FaceColor', None)))
            elif t == 'text':
                ax['texts'].append(dict(s=getattr(p, 'String', None), pos=getattr(p, 'Position', None)))
            elif t in ('specgraph.errorbarseries', 'errorbar'):
                ax['errorbars'].append(dict(x=np.atleast_1d(p.XData).astype(float), y=np.atleast_1d(p.YData).astype(float),
                                            l=np.atleast_1d(getattr(p, 'LData', getattr(p, 'YNegativeDelta', []))).astype(float),
                                            u=np.atleast_1d(getattr(p, 'UData', getattr(p, 'YPositiveDelta', []))).astype(float), color=getattr(p, 'Color', None)))
            elif t in ('specgraph.barseries', 'bar'):
                ax['bars'].append(dict(x=np.atleast_1d(p.XData).astype(float), y=np.atleast_1d(p.YData).astype(float)))
            elif t in ('specgraph.scattergroup', 'scatter'):
                ax['scatters'].append(dict(x=np.atleast_1d(p.XData).astype(float), y=np.atleast_1d(p.YData).astype(float), c=getattr(p, 'CData', None)))
            elif t == 'patch':
                V = np.asarray(getattr(p, 'Vertices', np.zeros((0, 2))))
                x = np.asarray(getattr(p, 'XData', [])); y = np.asarray(getattr(p, 'YData', []))
                if x.size == 0 and V.ndim == 2 and V.shape[0]: x, y = V[:, 0], V[:, 1]
                ax['patches'].append(dict(x=x, y=y, color=getattr(p, 'FaceColor', None)))
            else:
                visit(c, ax)
    visit(root, None)
    return axes
