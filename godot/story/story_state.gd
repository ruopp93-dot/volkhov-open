extends RefCounted

var episode={}
var pickup=-1
var phase="new"
var choice=""
var used=false
var muted=false

func setup(g):
 var raw=JSON.parse_string(FileAccess.get_file_as_string("res://story/episodes.json"))
 if not raw is Dictionary:return
 for key in ["id","title","pickup","destination","client","brief","note","vera","courier","reply","roma","choices"]:
  if not raw.has(key):return
 if not raw.choices is Dictionary:return
 for branch in ["roma","vera"]:
  if not raw.choices.get(branch) is Dictionary:return
  for key in ["answer","sender","message","benefit","used"]:
   if not raw.choices[branch].get(key) is String:return
 for i in mini(165,g.places.size()):
  if int(g.places[i][2])==int(raw.pickup):
   if not g.graph.has_point(int(raw.destination)) or g.ids_between(raw.pickup,raw.destination).is_empty():return
   pickup=i
   episode=raw
   first=raw
   for part in raw.next:
    if not g.graph.has_point(int(part.pickup)) or not g.graph.has_point(int(part.destination)) or g.ids_between(part.pickup,part.destination).is_empty():return
   for j in mini(165,g.places.size()):
    if int(g.places[j][2])==int(raw.next[0].pickup):theatre=j
   for row in raw.season:
    for variant in [row]+row.get("variants",{}).values():
     var a=int(variant.get("pickup",row.pickup))
     var b=int(variant.get("destination",row.destination))
     if not g.graph.has_point(a) or not g.graph.has_point(b) or g.ids_between(a,b).is_empty():return
     for place in mini(165,g.places.size()):
      if int(g.places[place][2])==a:
       sources[a]=place
       break
     if not sources.has(a):return
   season_ready=true
   return

var sources={}
var season_ready=false
var decisions={}
var dinners=0
var first={}
var theatre=-1
var chapter=0
var final_choice=""
var meal_used=false
var together=false
var help_ready=false
var receipt={}

func promised():
 return chapter>=2 and final_choice=="share"

func helper():
 return first.help[choice]

func can_help():
 return promised() and help_ready and receipt.is_empty()


func select_chapter(index):
 chapter=index
 episode=first
 if index==1:
  episode=first.next[0].duplicate()
  episode.merge(episode[choice],true)
 elif index==2:episode=first.next[1]
 elif index>=3:
  episode=first.season[index-3].duplicate(true)
  for key in episode.get("variants",{}):
   if decisions.values().has(key):episode.merge(episode.variants[key],true)

  if episode.id=="home":
   for field in ["brief","epilogue"]:
    episode[field]=episode[field].replace("{partner}",partner()).replace("{founder}",founder())

func partner():
 if decisions.get("night")=="cover":return "Рома"
 if promised():return helper().name
 if decisions.get("date")=="quiet":return "Лена"
 return ""

func founder():
 if decisions.get("wallet")=="key":return "Ася"
 if decisions.get("date")=="ask":return "Павел"
 return ""

func can_choose(key):
 if key=="team":return not partner().is_empty()
 if key=="office":return not founder().is_empty()
 return key=="solo"

func price(meters):
 var extra=0
 if chapter==8:
  if decisions.get("night")=="rush":extra+=600
  if decisions.get("wallet")=="key":extra+=200
 return clampi(440+meters*2,500,2700)+extra

func night_message():
 var msg="Ася добавила 200 ₽." if decisions.get("wallet")=="key" else "Ася оставила талон на ужин."
 if decisions.get("date")=="ask":
  msg+=" Лена оставила ужин."
  if decisions.get("night")=="rush":msg+=" Рома опоздал на автобус."
 elif decisions.get("night")=="rush":msg+=" Лена подменила Рому. Он успел на автобус."
 else:msg+=" Лена забрала заказ Павла."
 return msg


func snapshot():
 return {"v":3,"decisions":decisions.duplicate(),"dinners":dinners,"id":episode.get("id",""),"phase":phase,"choice":choice,"used":used,"muted":muted,
  "final":final_choice,"meal_used":meal_used,"together":together,"help_ready":help_ready,"receipt":receipt.duplicate()}

func tagged(batch):
 if pickup<0 or batch.size()!=1 or batch[0].size()<4:return false
 var job=batch[0]
 if job[3]!=episode.id or int(job[0])!=int(episode.destination):return false
 if job.size()==4:return chapter==0
 return job.size()>=6 and job[4]==episode.id+"_parcel" and job[5]==episode.recipient

func restore(data,orders):
 phase="new"
 choice=""
 muted=false
 used=false
 final_choice=""
 meal_used=false
 together=false
 help_ready=false
 receipt={}
 decisions={}
 dinners=0
 if pickup<0:return
 select_chapter(0)
 if data is Dictionary and (data.get("v")==1 or data.get("v")==2 or data.get("v")==3):
  if data.get("choice") in ["roma","vera"]:choice=data.choice
  if data.v>=2 and not choice.is_empty() and theatre>=0:
   for i in 2:
    if data.get("id")==first.next[i].id:select_chapter(i+1)
   if data.v==3 and season_ready and data.get("decisions") is Dictionary:
    decisions=data.decisions.duplicate()
    dinners=clampi(int(data.get("dinners",0)),0,2)
    for i in first.season.size():
     if data.get("id")==first.season[i].id:select_chapter(i+3)
  if data.get("id")==episode.id:
   if data.get("phase") in ["new","later","active","reply","complete"]:phase=data.phase
   muted=data.get("muted")==true
   used=data.get("used")==true
   if chapter>=2:
    together=data.get("together")==true
    if data.get("final") in ["keep","share"]:final_choice=data.final
    meal_used=data.get("meal_used")==true
    if promised():
     help_ready=data.get("help_ready")==true
     if data.get("receipt") is Dictionary:receipt=data.receipt.duplicate()
 if tagged(orders):phase="active"
 elif phase=="active":phase="later"
 if phase=="complete" and (choice.is_empty() or (chapter==2 and final_choice.is_empty())):phase="reply"

func ordinary_delivery():
 if phase!="complete" or theatre<0:return
 if chapter>=2 and (not season_ready or chapter>=first.season.size()+2):return
 select_chapter(chapter+1)
 phase="new"

func prepare(g):
 if pickup<0 or g.done<1 or g.resting or not g.orders.is_empty() or phase not in ["new","later"]:return false
 g.selected=[pickup,theatre,-1][chapter] if chapter<3 else sources[int(episode.pickup)]
 g.preview=g.ids_between(episode.pickup,episode.destination)
 var amount=price(roundi(g.road_length(g.preview)*3.05))
 g.pending=[[int(episode.destination),episode.client,amount,episode.id,episode.id+"_parcel",episode.recipient]]
 g.prepare_offer()
 phase="later"
 return true

func answer(branch):
 if phase!="reply":return false
 if chapter==0 and episode.choices.has(branch):choice=branch
 elif chapter==1 and branch=="next":pass
 elif chapter==2 and branch in ["keep","share"]:final_choice=branch
 elif chapter>=3 and episode.options.has(branch):
  if episode.id=="rally":
   if not can_choose(branch):return false
   decisions[episode.id]=branch
   select_chapter(chapter+1)
   phase="new"
   return true
  decisions[episode.id]=branch
  if chapter==8:
   if decisions.get("wallet")=="desk":dinners+=1
   if decisions.get("date")=="ask":dinners+=1
 else:return false
 phase="complete"
 return true

func available(branch):
 return not used and choice==branch

func lunch():
 return final_choice=="keep" and not meal_used

func packages():
 return 2 if chapter==2 and together else 1
