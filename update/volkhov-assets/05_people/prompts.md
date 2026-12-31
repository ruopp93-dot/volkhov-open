# Люди — «Через Волхов»
 
Профессиональные фотореалистичные референсы для моделирования пешеходов. Каждый лист — ортографические виды спереди, сбоку и сзади. Это **не UV-развёртки и не 3D-модели**; нуждаются в проверке соответствия видов перед моделированием.
 
## Общие требования
 
- 2 персонажа на лист, 2 ряда по 3 изображения (одинаковый персонаж и поза в каждом ряду).
- Слева направо: строго спереди, строго сбоку (90°), строго сзади.
- Полный рост (голова и стопы не обрезаны), нейтральная A-поза, руки на 20° от туловища, одинаковые длины конечностей и силуэт.
- Нейтральный светло-серый однотонный фон, рассеянное освещение без сильных теней.
- Человеческая анатомия, естественные лица, швы, ткани и обувь; повседневная российская одежда, без логотипов, знаменитостей, надписей и водяных знаков.
- Если качество лиц и одежды на общем листе недостаточно, повторить генерацию для каждого персонажа отдельно, не увеличивая искусственно разрешение.
 
## 01_pedestrians_adults.png — два взрослых пешехода
 
Use case: photorealistic-natural. Asset type: original game NPC character modeling turnaround sheet for a realistic open-world courier game taking place in autumn in Veliky Novgorod, Russia. A single high-resolution landscape studio reference contact sheet with exactly six full-body photos in TWO horizontal rows, each row containing three views of one fictional character: front, right side, back. Row 1: a realistic 38-year-old everyday adult man, average build and short dark hair, muted navy hip-length zip jacket, dark grey jeans, black walking shoes, no logos. Row 2: a realistic 32-year-old woman, dark shoulder-length hair tied back, beige hooded quilted coat, blue jeans, neutral grey walking shoes, no logos. Strict orthographic modeling reference: exact same individual, height, anatomy, outfit fit and styling across all three views of the row; full heads and both shoes entirely inside each cell, no overlaps, no clipping. Arms in relaxed neutral A-pose 20 degrees off sides, feet slightly apart. Front faces camera, side is perfectly 90 degrees, back faces away. Equal scale and head/foot baselines in rows, compact but separated. Flat diffused daylight studio photography, plain neutral light gray backdrop, minimal contact shadows, real human skin/hair/fabric textures, believable ordinary pedestrian appearance, realistic anatomical hands and limbs. No text, captions, grid lines, watermarks, props, cosmetic retouching, costume, illustrations or CG appearance. Wide professional reference sheet, crisp photorealism.
 
## 02_pedestrians_seniors.png — двое пожилых пешеходов
 
Use case: photorealistic-natural. Original fictional people for a photoreal game modeling turnaround sheet, authentic ordinary Veliky Novgorod residents in early autumn. Exactly six full-body photos arranged as two evenly spaced horizontal rows of three. Row 1: slender older man, 68 years old, short grey hair and natural wrinkles, olive green simple windbreaker, grey straight trousers, dark brown comfortable leather shoes. Row 2: elderly woman aged 72, fuller natural body shape, grey hair partly visible beneath a muted wool cap, burgundy mid-thigh padded coat, charcoal trousers, black practical shoes. Each row is the SAME person in front, true right profile (90 degrees), and back view. Neutral anatomy-focused A-pose, both hands unobstructed, arms 20 degrees out, feet shoulder-width, exact pose and clothing consistency across all views. Identical fixed camera height, orthographic rendering or distortion-free studio photography, aligned head and shoe baselines per row. All bodies fully visible with adequate margins. Soft diffused natural daylight on plain light grey studio background, almost imperceptible contact shadows, realistic skin, fabric and natural human proportions. No text/logos/watermark, celebrity resemblance, bags, sticks, accessories obstructing body, caricature or stylized CG. Professional model reference contact sheet.
 
## 03_pedestrians_young_workers.png — молодые взрослые/работники
 
Use case: photorealistic-natural. Photorealistic ordinary city NPC turnaround sheet for a realistic courier game set in Veliky Novgorod, Russia. Wide high-resolution two-row studio sheet, exactly three true orthographic full-body photos per row: front, right side and rear. Top row: original fictional 24-year-old young man, lean natural build, short light-brown hair, charcoal hooded sweatshirt beneath an unbranded sage-green lightweight jacket, blue denim and white low-top trainers. Bottom row: original fictional 45-year-old woman, practical middle-aged pedestrian with short auburn hair, dark teal hip-length trench jacket, loose black trousers and practical brown ankle boots. In each row show exactly the same person, face, garment details, seams, silhouette and identical A-pose from all angles, arms slightly out and feet neutral. Equal camera scale, full body from hair to soles with space around feet and head, consistent baselines per row, no overlap. Flat soft photographic daylight, neutral grey seamless studio background, realistic folds, roughness, fine cloth texture, believable everyday attire. No text, labels, watermarks, logos, bags covering body, mannequin faces, heroic poses, stylization or famous-person likenesses.
 
## 04_courier_turnaround.png — дополнительный референс главного курьера (по возможности)
 
Use case: photorealistic-natural. Asset type: consistent original video-game courier character design, image attached as a visual identity reference, not as the exact shot to recreate. Build one wide studio modeling turnaround of the fictional adult male courier in three full-body views in exact same neutral A-pose, front/right profile/back. Retain the reference man's recognizable face, age, charcoal knit beanie, orange insulated winter jacket, yellow delivery backpack with dark grey trim, black scarf, dark trousers and comfortable waterproof boots. Backpack unbranded, straps match every view. Realistic average adult proportions and human anatomy, identical scale and garment folds/details across views. Neutral pale grey seamless studio background, even soft light, no dramatic shadows, isolated bodies, full head, hands and feet within the frame. Photorealistic texture and portrait details, no text, logo, watermark, staged story, bike or other props.
 
Входной референс: `00_courier_existing_portrait_reference.jpg` — ранее созданный синтетический кадр из сериала, не новая развёртка. При редактировании/генерации по нему использовать ImageGen с reference image, предварительно просмотреть кадр.
 
## Приёмка
 
1. Проверить ровно 3 вида на персонажа, одинаковый костюм и пропорции, отсутствие лишних рук/пальцев/ног и обрезки.
2. Убедиться, что профиль действительно боковой, изображение сзади без видимого лица.
3. Сохранить исходные изображения PNG (не перерисовывать и не заменять процедурной графикой).
4. Добавить фактические размеры, SHA-256 и статус приёмки к манифесту.
5. Только затем использовать как референсы для моделирования, ретопологии, UV и риггинга.
