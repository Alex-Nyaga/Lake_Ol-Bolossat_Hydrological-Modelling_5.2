// ================================================================
// LAKE OL BOLOSSAT — 1995 MNDWI
// Landsat 5 — 06 February 1995
// NO THRESHOLDING
// ================================================================


// ================================================================
// 1. STUDY AREA
// ================================================================

var studyArea = ee.FeatureCollection(
  'projects/ee-kariukinyaga22/assets/Basin_Boundary_Lake_OlBolossat'
);

Map.centerObject(studyArea, 11);

Map.addLayer(
  studyArea,
  {color: 'red'},
  'Ol Bolossat Basin'
);


// ================================================================
// 2. LOAD LANDSAT 5 COLLECTION
// ================================================================

var L5_1995 = ee.ImageCollection(
  'LANDSAT/LT05/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '1995-02-06',
  '1995-02-07'
);


// ================================================================
// 3. CHECK THE IMAGE
// ================================================================

print(
  'Number of images on 06 February 1995:',
  L5_1995.size()
);

print(
  'Image IDs:',
  L5_1995.aggregate_array('LANDSAT_PRODUCT_ID')
);

print(
  'Acquisition dates:',
  L5_1995.aggregate_array('DATE_ACQUIRED')
);

print(
  'Cloud cover:',
  L5_1995.aggregate_array('CLOUD_COVER')
);


// ================================================================
// 4. GET THE FIRST IMAGE FROM THE COLLECTION
// ================================================================

var image1995 = ee.Image(
  L5_1995.first()
);

print(
  'Selected 1995 image:',
  image1995
);


// ================================================================
// 5. CLOUD MASK
// ================================================================

var qa = image1995.select('QA_PIXEL');

var mask = qa.bitwiseAnd(1 << 3).eq(0)
  .and(qa.bitwiseAnd(1 << 4).eq(0));

image1995 = image1995.updateMask(mask);


// ================================================================
// 6. CALCULATE MNDWI
//
// Landsat 5 TM
//
// Green = SR_B2
// SWIR1 = SR_B5
//
// MNDWI = (Green - SWIR1)
//         ----------------
//         (Green + SWIR1)
// ================================================================

var MNDWI_1995 = image1995
  .normalizedDifference([
    'SR_B2',
    'SR_B5'
  ])
  .rename('MNDWI_1995')
  .clip(studyArea);


// ================================================================
// 7. VISUALIZATION
// ================================================================

var mndwiVis = {
  min: -0.5,
  max: 0.8,
  palette: [
    '8c510a',
    'd8b365',
    'f6e8c3',
    'c7eae5',
    '5ab4ac',
    '01665e'
  ]
};


Map.addLayer(
  MNDWI_1995,
  mndwiVis,
  'MNDWI 1995'
);


// ================================================================
// 8. STATISTICS
// ================================================================

print(
  '1995 MNDWI statistics:',
  MNDWI_1995.reduceRegion({
    reducer: ee.Reducer.minMax()
      .combine({
        reducer2: ee.Reducer.mean(),
        sharedInputs: true
      }),
    geometry: studyArea.geometry(),
    scale: 30,
    maxPixels: 1e13
  })
);


// ================================================================
// 9. EXPORT
// ================================================================

Export.image.toDrive({
  image: MNDWI_1995,
  description: 'OlBolossat_MNDWI_1995',
  folder: 'Ol_Bolossat_MNDWI',
  fileNamePrefix: 'OlBolossat_MNDWI_1995',
  region: studyArea.geometry(),
  scale: 30,
  crs: 'EPSG:4326',
  maxPixels: 1e13
});









// ================================================================
// LAKE OL BOLOSSAT — 2025 MNDWI
// Landsat 8 + Landsat 9
// June–September 2025
// NO THRESHOLDING
// ================================================================


// ================================================================
// 1. STUDY AREA
// ================================================================

var studyArea = ee.FeatureCollection(
  'projects/ee-kariukinyaga22/assets/Basin_Boundary_Lake_OlBolossat'
);

Map.centerObject(studyArea, 11);

Map.addLayer(
  studyArea,
  {color: 'red'},
  'Ol Bolossat Basin'
);


// ================================================================
// 2. CLOUD MASK
// ================================================================

function maskClouds(image) {

  var qa = image.select('QA_PIXEL');

  var mask = qa.bitwiseAnd(1 << 3).eq(0)   // Cloud
    .and(qa.bitwiseAnd(1 << 4).eq(0));     // Cloud shadow

  return image.updateMask(mask);
}


// ================================================================
// 3. MNDWI FUNCTION — LANDSAT 8/9
//
// Green = SR_B3
// SWIR1 = SR_B6
// ================================================================

function calculateMNDWI89(image) {

  return image
    .normalizedDifference([
      'SR_B3',
      'SR_B6'
    ])
    .rename('MNDWI')
    .copyProperties(
      image,
      ['system:time_start']
    );
}


// ================================================================
// 4. LANDSAT 8 — 2025
// ================================================================

var L8_2025 = ee.ImageCollection(
  'LANDSAT/LC08/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '2025-06-01',
  '2025-10-01'
)
.map(maskClouds)
.map(calculateMNDWI89);


// ================================================================
// 5. LANDSAT 9 — 2025
// ================================================================

var L9_2025 = ee.ImageCollection(
  'LANDSAT/LC09/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '2025-06-01',
  '2025-10-01'
)
.map(maskClouds)
.map(calculateMNDWI89);


// ================================================================
// 6. MERGE LANDSAT 8 + 9
// ================================================================

var L89_2025 = L8_2025.merge(L9_2025);


// ================================================================
// 7. CHECK SCENE COUNT
// ================================================================

print(
  'Landsat 8 scenes — 2025:',
  L8_2025.size()
);

print(
  'Landsat 9 scenes — 2025:',
  L9_2025.size()
);

print(
  'Total Landsat 8 + 9 scenes — 2025:',
  L89_2025.size()
);


// ================================================================
// 8. SHOW ACQUISITION DATES
// ================================================================

print(
  '2025 acquisition dates:',
  L89_2025.aggregate_array('DATE_ACQUIRED')
);


// ================================================================
// 9. CREATE MEDIAN MNDWI COMPOSITE
// ================================================================

var MNDWI_2025 = L89_2025
  .median()
  .clip(studyArea)
  .rename('MNDWI_2025');


// ================================================================
// 10. MNDWI VISUALIZATION
// ================================================================

var mndwiVis = {
  min: -0.5,
  max: 0.8,
  palette: [
    '8c510a',
    'd8b365',
    'f6e8c3',
    'c7eae5',
    '5ab4ac',
    '01665e'
  ]
};


Map.addLayer(
  MNDWI_2025,
  mndwiVis,
  'MNDWI 2025'
);


// ================================================================
// 11. STATISTICS
// ================================================================

print(
  '2025 MNDWI statistics:',
  MNDWI_2025.reduceRegion({
    reducer: ee.Reducer.minMax()
      .combine({
        reducer2: ee.Reducer.mean(),
        sharedInputs: true
      }),
    geometry: studyArea.geometry(),
    scale: 30,
    maxPixels: 1e13
  })
);


// ================================================================
// 12. EXPORT
// ================================================================

Export.image.toDrive({
  image: MNDWI_2025,
  description: 'OlBolossat_MNDWI_2025',
  folder: 'Ol_Bolossat_MNDWI',
  fileNamePrefix: 'OlBolossat_MNDWI_2025',
  region: studyArea.geometry(),
  scale: 30,
  crs: 'EPSG:4326',
  maxPixels: 1e13
});







// ================================================================
// LAKE OL BOLOSSAT — 2005 MNDWI
//
// Landsat 7
// All 2005 scenes with <=20% scene cloud cover
//
// Purpose:
// Reduce Landsat 7 SLC-off striping through multi-date compositing
//
// NO MNDWI THRESHOLDING
// ================================================================


// ================================================================
// 1. STUDY AREA
// ================================================================

var studyArea = ee.FeatureCollection(
  'projects/ee-kariukinyaga22/assets/Basin_Boundary_Lake_OlBolossat'
);

Map.centerObject(studyArea, 11);

Map.addLayer(
  studyArea,
  {color: 'red'},
  'Ol Bolossat Basin'
);


// ================================================================
// 2. CLOUD / SHADOW MASK
// ================================================================

function maskL7(image) {

  var qa = image.select('QA_PIXEL');

  var mask = qa
    .bitwiseAnd(1 << 1).eq(0)   // Dilated cloud
    .and(qa.bitwiseAnd(1 << 3).eq(0))  // Cloud
    .and(qa.bitwiseAnd(1 << 4).eq(0))  // Cloud shadow
    .and(qa.bitwiseAnd(1 << 5).eq(0)); // Snow

  return image.updateMask(mask);
}


// ================================================================
// 3. LOAD LOW-CLOUD LANDSAT 7 IMAGERY
// ALL OF 2005
// <=20% CLOUD COVER
// ================================================================

var L7_2005 = ee.ImageCollection(
  'LANDSAT/LE07/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '2005-01-01',
  '2006-01-01'
)
.filter(
  ee.Filter.lte('CLOUD_COVER', 20)
)
.map(maskL7);


// ================================================================
// 4. CHECK IMAGERY
// ================================================================

print(
  '2005 low-cloud Landsat 7 scenes:',
  L7_2005.size()
);

print(
  'Dates used:',
  L7_2005.aggregate_array('DATE_ACQUIRED')
);

print(
  'Cloud cover:',
  L7_2005.aggregate_array('CLOUD_COVER')
);


// ================================================================
// 5. CREATE REFLECTANCE COMPOSITE
// ================================================================

var composite2005 = L7_2005
  .median()
  .clip(studyArea);


// ================================================================
// 6. CALCULATE MNDWI
//
// Landsat 7 TM:
//
// Green = SR_B2
// SWIR1 = SR_B5
//
// MNDWI = (Green - SWIR1)
//          ----------------
//          (Green + SWIR1)
// ================================================================

var MNDWI_2005 = composite2005
  .normalizedDifference([
    'SR_B2',
    'SR_B5'
  ])
  .rename('MNDWI_2005')
  .clip(studyArea);


// ================================================================
// 7. MNDWI VISUALIZATION
// ================================================================

var mndwiVis = {
  min: -0.5,
  max: 0.8,
  palette: [
    '8c510a',
    'd8b365',
    'f6e8c3',
    'c7eae5',
    '5ab4ac',
    '01665e'
  ]
};

Map.addLayer(
  MNDWI_2005,
  mndwiVis,
  'MNDWI 2005 — Final'
);


// ================================================================
// 8. OPTIONAL TRUE-COLOR CHECK
// ================================================================

Map.addLayer(
  composite2005,
  {
    bands: [
      'SR_B3',
      'SR_B2',
      'SR_B1'
    ],
    min: 0.03,
    max: 0.30
  },
  '2005 True Color Composite',
  false
);


// ================================================================
// 9. VALID OBSERVATION COUNT
// ================================================================

var observationCount = L7_2005
  .select('SR_B2')
  .count()
  .clip(studyArea);

Map.addLayer(
  observationCount,
  {
    min: 0,
    max: 12,
    palette: [
      '440154',
      '414487',
      '2a788e',
      '22a884',
      '7ad151',
      'fde725'
    ]
  },
  '2005 Valid Observation Count',
  false
);


// ================================================================
// 10. MNDWI STATISTICS
// ================================================================

print(
  '2005 MNDWI statistics:',
  MNDWI_2005.reduceRegion({
    reducer: ee.Reducer.minMax()
      .combine({
        reducer2: ee.Reducer.mean(),
        sharedInputs: true
      }),
    geometry: studyArea.geometry(),
    scale: 30,
    maxPixels: 1e13
  })
);


// ================================================================
// 11. EXPORT
// ================================================================

Export.image.toDrive({
  image: MNDWI_2005,
  description: 'OlBolossat_MNDWI_2005_Final',
  folder: 'Ol_Bolossat_MNDWI',
  fileNamePrefix: 'OlBolossat_MNDWI_2005_Final',
  region: studyArea.geometry(),
  scale: 30,
  crs: 'EPSG:4326',
  maxPixels: 1e13
});








// ================================================================
// LAKE OL BOLLOSSAT — 2015 MNDWI
// Landsat 8
// June–September 2015
// NO THRESHOLDING
// ================================================================


// ================================================================
// 1. STUDY AREA
// ================================================================

var studyArea = ee.FeatureCollection(
  'projects/ee-kariukinyaga22/assets/Basin_Boundary_Lake_OlBolossat'
);

Map.centerObject(studyArea, 11);

Map.addLayer(
  studyArea,
  {color: 'red'},
  'Ol Bolossat Basin'
);


// ================================================================
// 2. CLOUD + SHADOW MASK
// ================================================================

function maskL8(image) {

  var qa = image.select('QA_PIXEL');

  var mask = qa
    .bitwiseAnd(1 << 1).eq(0)   // Dilated cloud
    .and(qa.bitwiseAnd(1 << 3).eq(0))  // Cloud
    .and(qa.bitwiseAnd(1 << 4).eq(0))  // Cloud shadow
    .and(qa.bitwiseAnd(1 << 5).eq(0)); // Snow

  return image.updateMask(mask);
}


// ================================================================
// 3. LANDSAT 8 — 2015
// JUNE 1 – SEPTEMBER 30
// ================================================================

var L8_2015 = ee.ImageCollection(
  'LANDSAT/LC08/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '2015-06-01',
  '2015-10-01'
)
.map(maskL8);


// ================================================================
// 4. CHECK AVAILABLE SCENES
// ================================================================

print(
  'Landsat 8 scenes — 2015:',
  L8_2015.size()
);

print(
  '2015 acquisition dates:',
  L8_2015.aggregate_array('DATE_ACQUIRED')
);

print(
  '2015 cloud cover:',
  L8_2015.aggregate_array('CLOUD_COVER')
);

print(
  '2015 scene IDs:',
  L8_2015.aggregate_array('LANDSAT_PRODUCT_ID')
);


// ================================================================
// 5. CREATE REFLECTANCE MEDIAN COMPOSITE
// ================================================================

var composite2015 = L8_2015
  .median()
  .clip(studyArea);


// ================================================================
// 6. CALCULATE MNDWI
//
// Landsat 8:
// Green = SR_B3
// SWIR1 = SR_B6
//
// MNDWI = (Green - SWIR1)
//          ----------------
//          (Green + SWIR1)
// ================================================================

var MNDWI_2015 = composite2015
  .normalizedDifference([
    'SR_B3',
    'SR_B6'
  ])
  .rename('MNDWI_2015')
  .clip(studyArea);


// ================================================================
// 7. MNDWI VISUALIZATION
// ================================================================

var mndwiVis = {
  min: -0.5,
  max: 0.8,
  palette: [
    '8c510a',
    'd8b365',
    'f6e8c3',
    'c7eae5',
    '5ab4ac',
    '01665e'
  ]
};

Map.addLayer(
  MNDWI_2015,
  mndwiVis,
  'MNDWI 2015'
);


// ================================================================
// 8. OPTIONAL TRUE-COLOR COMPOSITE
// ================================================================

Map.addLayer(
  composite2015,
  {
    bands: [
      'SR_B4',
      'SR_B3',
      'SR_B2'
    ],
    min: 0.03,
    max: 0.30
  },
  '2015 True Color Composite',
  false
);


// ================================================================
// 9. VALID OBSERVATION COUNT
// ================================================================

var observationCount2015 = L8_2015
  .select('SR_B3')
  .count()
  .clip(studyArea);

Map.addLayer(
  observationCount2015,
  {
    min: 0,
    max: 10,
    palette: [
      '440154',
      '414487',
      '2a788e',
      '22a884',
      '7ad151',
      'fde725'
    ]
  },
  '2015 Valid Observation Count',
  false
);


// ================================================================
// 10. MNDWI STATISTICS
// ================================================================

print(
  '2015 MNDWI statistics:',
  MNDWI_2015.reduceRegion({
    reducer: ee.Reducer.minMax()
      .combine({
        reducer2: ee.Reducer.mean(),
        sharedInputs: true
      }),
    geometry: studyArea.geometry(),
    scale: 30,
    maxPixels: 1e13
  })
);


// ================================================================
// 11. EXPORT
// ================================================================

Export.image.toDrive({
  image: MNDWI_2015,
  description: 'OlBolossat_MNDWI_2015',
  folder: 'Ol_Bolossat_MNDWI',
  fileNamePrefix: 'OlBolossat_MNDWI_2015',
  region: studyArea.geometry(),
  scale: 30,
  crs: 'EPSG:4326',
  maxPixels: 1e13
});




// ================================================================
// LAKE OL BOLOSSAT BASIN — NDVI 1995, 2005, 2015 & 2025
//
// SAME IMAGERY CRITERIA AS MNDWI WORKFLOW
//
// 1995 → Landsat 5, 06 February 1995
// 2005 → Landsat 7, all scenes with <=20% cloud cover
// 2015 → Landsat 8, June–September 2015
// 2025 → Landsat 8 + Landsat 9, June–September 2025
//
// NO NDVI THRESHOLDING
// 30 m resolution
// CRS: EPSG:4326
// ================================================================


// ================================================================
// 1. STUDY AREA
// ================================================================

var studyArea = ee.FeatureCollection(
  'projects/ee-kariukinyaga22/assets/Basin_Boundary_Lake_OlBolossat'
);

Map.centerObject(studyArea, 11);

Map.addLayer(
  studyArea,
  {color: 'red'},
  'Ol Bolossat Basin'
);


// ================================================================
// 2. COMMON CLOUD MASK
// ================================================================
//
// Used for Landsat 7, 8 and 9.
// Removes:
//   Bit 1 → Dilated cloud
//   Bit 3 → Cloud
//   Bit 4 → Cloud shadow
//   Bit 5 → Snow
//
// ================================================================

function maskLandsat(image) {

  var qa = image.select('QA_PIXEL');

  var mask = qa
    .bitwiseAnd(1 << 1).eq(0)   // Dilated cloud
    .and(qa.bitwiseAnd(1 << 3).eq(0))  // Cloud
    .and(qa.bitwiseAnd(1 << 4).eq(0))  // Cloud shadow
    .and(qa.bitwiseAnd(1 << 5).eq(0)); // Snow

  return image.updateMask(mask);
}


// ================================================================
// 3. NDVI VISUALIZATION
// ================================================================
//
// NDVI range:
// -1 → 1
//
// Typical interpretation:
// < 0       Water / bare surfaces
// 0–0.2     Bare soil / sparse vegetation
// 0.2–0.5   Moderate vegetation
// > 0.5     Dense vegetation
//
// NO CLASSIFICATION IS APPLIED HERE.
// ================================================================

var ndviVis = {
  min: -0.2,
  max: 0.8,
  palette: [
    '8c510a',
    'd8b365',
    'f6e8c3',
    'c7eae5',
    '5ab4ac',
    '01665e'
  ]
};


// ================================================================
// 4. NDVI FUNCTION — LANDSAT 5 / 7
//
// Landsat 5 TM:
// NIR  = SR_B4
// Red  = SR_B3
//
// Landsat 7 ETM+:
// NIR  = SR_B4
// Red  = SR_B3
//
// NDVI = (NIR - Red) / (NIR + Red)
// ================================================================

function calculateNDVI57(image) {

  return image
    .normalizedDifference([
      'SR_B4',
      'SR_B3'
    ])
    .rename('NDVI')
    .copyProperties(
      image,
      ['system:time_start', 'DATE_ACQUIRED']
    );
}


// ================================================================
// 5. NDVI FUNCTION — LANDSAT 8 / 9
//
// Landsat 8/9:
// NIR  = SR_B5
// Red  = SR_B4
//
// NDVI = (NIR - Red) / (NIR + Red)
// ================================================================

function calculateNDVI89(image) {

  return image
    .normalizedDifference([
      'SR_B5',
      'SR_B4'
    ])
    .rename('NDVI')
    .copyProperties(
      image,
      ['system:time_start', 'DATE_ACQUIRED']
    );
}


// ================================================================
// ================================================================
// 1995 NDVI
// Landsat 5
// 06 February 1995
// ================================================================
// ================================================================


// ================================================================
// 6. LOAD LANDSAT 5 — 06 FEBRUARY 1995
// ================================================================

var L5_1995 = ee.ImageCollection(
  'LANDSAT/LT05/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '1995-02-06',
  '1995-02-07'
);


// ================================================================
// 7. CHECK 1995 IMAGE
// ================================================================

print(
  '================================================',
  '1995 NDVI'
);

print(
  'Number of images on 06 February 1995:',
  L5_1995.size()
);

print(
  '1995 Image IDs:',
  L5_1995.aggregate_array('LANDSAT_PRODUCT_ID')
);

print(
  '1995 Acquisition dates:',
  L5_1995.aggregate_array('DATE_ACQUIRED')
);

print(
  '1995 Cloud cover:',
  L5_1995.aggregate_array('CLOUD_COVER')
);


// ================================================================
// 8. GET THE SAME 1995 IMAGE
// ================================================================

var image1995 = ee.Image(
  L5_1995.first()
);

print(
  'Selected 1995 image:',
  image1995
);


// ================================================================
// 9. CLOUD MASK 1995
// ================================================================

image1995 = maskLandsat(image1995);


// ================================================================
// 10. CALCULATE NDVI 1995
// ================================================================

var NDVI_1995 = image1995
  .normalizedDifference([
    'SR_B4',   // NIR
    'SR_B3'    // Red
  ])
  .rename('NDVI_1995')
  .clip(studyArea);


// ================================================================
// 11. DISPLAY NDVI 1995
// ================================================================

Map.addLayer(
  NDVI_1995,
  ndviVis,
  'NDVI 1995'
);


// ================================================================
// 12. 1995 NDVI STATISTICS
// ================================================================

print(
  '1995 NDVI statistics:',
  NDVI_1995.reduceRegion({
    reducer: ee.Reducer.minMax()
      .combine({
        reducer2: ee.Reducer.mean(),
        sharedInputs: true
      }),
    geometry: studyArea.geometry(),
    scale: 30,
    maxPixels: 1e13
  })
);


// ================================================================
// 13. EXPORT NDVI 1995
// ================================================================

Export.image.toDrive({
  image: NDVI_1995,
  description: 'OlBolossat_NDVI_1995',
  folder: 'Ol_Bolossat_NDVI',
  fileNamePrefix: 'OlBolossat_NDVI_1995',
  region: studyArea.geometry(),
  scale: 30,
  crs: 'EPSG:4326',
  maxPixels: 1e13
});


// ================================================================
// ================================================================
// 2005 NDVI
// Landsat 7
// ALL 2005 SCENES WITH <=20% CLOUD COVER
// ================================================================
// ================================================================


// ================================================================
// 14. LOAD LANDSAT 7 — 2005
// ================================================================

var L7_2005 = ee.ImageCollection(
  'LANDSAT/LE07/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '2005-01-01',
  '2006-01-01'
)
.filter(
  ee.Filter.lte('CLOUD_COVER', 20)
)
.map(maskLandsat);


// ================================================================
// 15. CHECK 2005 IMAGERY
// ================================================================

print(
  '================================================',
  '2005 NDVI'
);

print(
  '2005 low-cloud Landsat 7 scenes:',
  L7_2005.size()
);

print(
  '2005 Dates used:',
  L7_2005.aggregate_array('DATE_ACQUIRED')
);

print(
  '2005 Cloud cover:',
  L7_2005.aggregate_array('CLOUD_COVER')
);

print(
  '2005 Scene IDs:',
  L7_2005.aggregate_array('LANDSAT_PRODUCT_ID')
);


// ================================================================
// 16. CREATE 2005 REFLECTANCE MEDIAN COMPOSITE
// ================================================================

var composite2005 = L7_2005
  .median()
  .clip(studyArea);


// ================================================================
// 17. CALCULATE NDVI 2005
//
// NIR = SR_B4
// Red = SR_B3
// ================================================================

var NDVI_2005 = composite2005
  .normalizedDifference([
    'SR_B4',
    'SR_B3'
  ])
  .rename('NDVI_2005')
  .clip(studyArea);


// ================================================================
// 18. DISPLAY NDVI 2005
// ================================================================

Map.addLayer(
  NDVI_2005,
  ndviVis,
  'NDVI 2005'
);


// ================================================================
// 19. OPTIONAL TRUE COLOR 2005
// ================================================================

Map.addLayer(
  composite2005,
  {
    bands: [
      'SR_B3',
      'SR_B2',
      'SR_B1'
    ],
    min: 0.03,
    max: 0.30
  },
  '2005 True Color Composite',
  false
);


// ================================================================
// 20. VALID OBSERVATION COUNT 2005
// ================================================================

var observationCount2005 = L7_2005
  .select('SR_B4')
  .count()
  .clip(studyArea);

Map.addLayer(
  observationCount2005,
  {
    min: 0,
    max: 12,
    palette: [
      '440154',
      '414487',
      '2a788e',
      '22a884',
      '7ad151',
      'fde725'
    ]
  },
  '2005 Valid Observation Count',
  false
);


// ================================================================
// 21. 2005 NDVI STATISTICS
// ================================================================

print(
  '2005 NDVI statistics:',
  NDVI_2005.reduceRegion({
    reducer: ee.Reducer.minMax()
      .combine({
        reducer2: ee.Reducer.mean(),
        sharedInputs: true
      }),
    geometry: studyArea.geometry(),
    scale: 30,
    maxPixels: 1e13
  })
);


// ================================================================
// 22. EXPORT NDVI 2005
// ================================================================

Export.image.toDrive({
  image: NDVI_2005,
  description: 'OlBolossat_NDVI_2005_Final',
  folder: 'Ol_Bolossat_NDVI',
  fileNamePrefix: 'OlBolossat_NDVI_2005_Final',
  region: studyArea.geometry(),
  scale: 30,
  crs: 'EPSG:4326',
  maxPixels: 1e13
});


// ================================================================
// ================================================================
// 2015 NDVI
// Landsat 8
// JUNE–SEPTEMBER 2015
// ================================================================
// ================================================================


// ================================================================
// 23. LOAD LANDSAT 8 — 2015
// ================================================================

var L8_2015 = ee.ImageCollection(
  'LANDSAT/LC08/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '2015-06-01',
  '2015-10-01'
)
.map(maskLandsat);


// ================================================================
// 24. CHECK 2015 IMAGERY
// ================================================================

print(
  '================================================',
  '2015 NDVI'
);

print(
  'Landsat 8 scenes — 2015:',
  L8_2015.size()
);

print(
  '2015 Acquisition dates:',
  L8_2015.aggregate_array('DATE_ACQUIRED')
);

print(
  '2015 Cloud cover:',
  L8_2015.aggregate_array('CLOUD_COVER')
);

print(
  '2015 Scene IDs:',
  L8_2015.aggregate_array('LANDSAT_PRODUCT_ID')
);


// ================================================================
// 25. CREATE 2015 REFLECTANCE MEDIAN COMPOSITE
// ================================================================

var composite2015 = L8_2015
  .median()
  .clip(studyArea);


// ================================================================
// 26. CALCULATE NDVI 2015
//
// NIR = SR_B5
// Red = SR_B4
// ================================================================

var NDVI_2015 = composite2015
  .normalizedDifference([
    'SR_B5',
    'SR_B4'
  ])
  .rename('NDVI_2015')
  .clip(studyArea);


// ================================================================
// 27. DISPLAY NDVI 2015
// ================================================================

Map.addLayer(
  NDVI_2015,
  ndviVis,
  'NDVI 2015'
);


// ================================================================
// 28. OPTIONAL TRUE COLOR 2015
// ================================================================

Map.addLayer(
  composite2015,
  {
    bands: [
      'SR_B4',
      'SR_B3',
      'SR_B2'
    ],
    min: 0.03,
    max: 0.30
  },
  '2015 True Color Composite',
  false
);


// ================================================================
// 29. VALID OBSERVATION COUNT 2015
// ================================================================

var observationCount2015 = L8_2015
  .select('SR_B5')
  .count()
  .clip(studyArea);

Map.addLayer(
  observationCount2015,
  {
    min: 0,
    max: 10,
    palette: [
      '440154',
      '414487',
      '2a788e',
      '22a884',
      '7ad151',
      'fde725'
    ]
  },
  '2015 Valid Observation Count',
  false
);


// ================================================================
// 30. 2015 NDVI STATISTICS
// ================================================================

print(
  '2015 NDVI statistics:',
  NDVI_2015.reduceRegion({
    reducer: ee.Reducer.minMax()
      .combine({
        reducer2: ee.Reducer.mean(),
        sharedInputs: true
      }),
    geometry: studyArea.geometry(),
    scale: 30,
    maxPixels: 1e13
  })
);


// ================================================================
// 31. EXPORT NDVI 2015
// ================================================================

Export.image.toDrive({
  image: NDVI_2015,
  description: 'OlBolossat_NDVI_2015',
  folder: 'Ol_Bolossat_NDVI',
  fileNamePrefix: 'OlBolossat_NDVI_2015',
  region: studyArea.geometry(),
  scale: 30,
  crs: 'EPSG:4326',
  maxPixels: 1e13
});


// ================================================================
// ================================================================
// 2025 NDVI
// Landsat 8 + Landsat 9
// JUNE–SEPTEMBER 2025
// ================================================================
// ================================================================


// ================================================================
// 32. LANDSAT 8 — 2025
// ================================================================

var L8_2025 = ee.ImageCollection(
  'LANDSAT/LC08/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '2025-06-01',
  '2025-10-01'
)
.map(maskLandsat);


// ================================================================
// 33. LANDSAT 9 — 2025
// ================================================================

var L9_2025 = ee.ImageCollection(
  'LANDSAT/LC09/C02/T1_L2'
)
.filterBounds(studyArea)
.filterDate(
  '2025-06-01',
  '2025-10-01'
)
.map(maskLandsat);


// ================================================================
// 34. MERGE LANDSAT 8 + 9
// ================================================================

var L89_2025 = L8_2025.merge(L9_2025);


// ================================================================
// 35. CHECK 2025 IMAGERY
// ================================================================

print(
  '================================================',
  '2025 NDVI'
);

print(
  'Landsat 8 scenes — 2025:',
  L8_2025.size()
);

print(
  'Landsat 9 scenes — 2025:',
  L9_2025.size()
);

print(
  'Total Landsat 8 + 9 scenes — 2025:',
  L89_2025.size()
);

print(
  '2025 Acquisition dates:',
  L89_2025.aggregate_array('DATE_ACQUIRED')
);

print(
  '2025 Cloud cover:',
  L89_2025.aggregate_array('CLOUD_COVER')
);

print(
  '2025 Scene IDs:',
  L89_2025.aggregate_array('LANDSAT_PRODUCT_ID')
);


// ================================================================
// 36. CREATE 2025 REFLECTANCE MEDIAN COMPOSITE
// ================================================================

var composite2025 = L89_2025
  .median()
  .clip(studyArea);


// ================================================================
// 37. CALCULATE NDVI 2025
//
// NIR = SR_B5
// Red = SR_B4
// ================================================================

var NDVI_2025 = composite2025
  .normalizedDifference([
    'SR_B5',
    'SR_B4'
  ])
  .rename('NDVI_2025')
  .clip(studyArea);


// ================================================================
// 38. DISPLAY NDVI 2025
// ================================================================

Map.addLayer(
  NDVI_2025,
  ndviVis,
  'NDVI 2025'
);


// ================================================================
// 39. OPTIONAL TRUE COLOR 2025
// ================================================================

Map.addLayer(
  composite2025,
  {
    bands: [
      'SR_B4',
      'SR_B3',
      'SR_B2'
    ],
    min: 0.03,
    max: 0.30
  },
  '2025 True Color Composite',
  false
);


// ================================================================
// 40. VALID OBSERVATION COUNT 2025
// ================================================================

var observationCount2025 = L89_2025
  .select('SR_B5')
  .count()
  .clip(studyArea);

Map.addLayer(
  observationCount2025,
  {
    min: 0,
    max: 12,
    palette: [
      '440154',
      '414487',
      '2a788e',
      '22a884',
      '7ad151',
      'fde725'
    ]
  },
  '2025 Valid Observation Count',
  false
);


// ================================================================
// 41. 2025 NDVI STATISTICS
// ================================================================

print(
  '2025 NDVI statistics:',
  NDVI_2025.reduceRegion({
    reducer: ee.Reducer.minMax()
      .combine({
        reducer2: ee.Reducer.mean(),
        sharedInputs: true
      }),
    geometry: studyArea.geometry(),
    scale: 30,
    maxPixels: 1e13
  })
);


// ================================================================
// 42. EXPORT NDVI 2025
// ================================================================

Export.image.toDrive({
  image: NDVI_2025,
  description: 'OlBolossat_NDVI_2025',
  folder: 'Ol_Bolossat_NDVI',
  fileNamePrefix: 'OlBolossat_NDVI_2025',
  region: studyArea.geometry(),
  scale: 30,
  crs: 'EPSG:4326',
  maxPixels: 1e13
});


// ================================================================
// 43. FINAL MESSAGE
// ================================================================

print(
  '================================================',
  'NDVI PROCESSING COMPLETE'
);

print(
  'Outputs:',
  'NDVI 1995, NDVI 2005, NDVI 2015, NDVI 2025'
);

print(
  'All outputs use:',
  '30 m resolution, EPSG:4326, same Ol Bolossat Basin boundary'
);