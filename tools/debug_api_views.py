import api.views as v
print('file=', v.__file__)
print('has deleteNote=', hasattr(v, 'deleteNote'))
print('delete names=', [name for name in dir(v) if 'delete' in name.lower()])
print('all names=', [name for name in dir(v) if name in {'getRoutes','getNotes','getNote','createNote','updateNote','deleteNote'}])
