import osmium as o,json,math
P=[]
for n in o.FileProcessor('region.pbf',o.osm.NODE).with_filter(o.filter.KeyFilter('highway','railway','historic','amenity','public_transport','natural','tourism','barrier')):
 if 31.138<n.lon<31.446 and 58.468<n.lat<58.664:
  t=dict(n.tags)
  P.append([round((n.lon-31.275)*111320*math.cos(math.radians(58.521)),2),round((n.lat-58.521)*111320,2),t])
json.dump(P,open('points.json','w'),ensure_ascii=False)
