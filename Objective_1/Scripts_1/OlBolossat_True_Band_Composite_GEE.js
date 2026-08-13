// ============================================================================
// LAKE OL BOLOSSAT
// FINAL TRUE-COLOUR COMPOSITES
// 1995 | 2005 | 2015 | 2025
//
// 2005 = LANDSAT 7 SLC-OFF REPAIR
//
// DRY SEASON:
// January-May + October-December
//
// CLOUD:
// <= 20%
//
// RESOLUTION:
// 30 m
//
// IMPORTANT:
// ONLY RGB BANDS ARE USED FOR THE FINAL TRUE-COLOUR PRODUCTS.
// ============================================================================


// ============================================================================
// 1. STUDY AREA
// ============================================================================

var studyArea = ee.FeatureCollection(
  'projects/ee-kariukinyaga22/assets/Basin_Boundary_Lake_OlBolossat'
);

var roi = studyArea.geometry();

Map.centerObject(roi, 11);

Map.addLayer(
  studyArea,
  {color: 'yellow'},
  'Lake Ol Bolossat Boundary',
  true
);


// ============================================================================
// 2. SETTINGS
// ============================================================================

var MAX_CLOUD = 20;

var SCALE = 30;

var CRS = 'EPSG:4326';


// ============================================================================
// 3. RGB VISUALIZATION
// ============================================================================

var RGB_VIS = {
  bands: [
    'RED',
    'GREEN',
    'BLUE'
  ],
  min: 0.02,
  max: 0.30,
  gamma: 1.15
};


// ============================================================================
// 4. DRY SEASON
// ============================================================================
//
// January-May
// October-December
//
// June-September excluded
// ============================================================================

function drySeason(image) {

  var month = ee.Date(
    image.get('system:time_start')
  ).get('month');

  return image.updateMask(
    month.lte(5).or(
      month.gte(10)
    )
  );
}


// ============================================================================
// 5. LANDSAT 5 / 7 PREPROCESSING
// ============================================================================

function prepL57(image) {

  var qa = image.select('QA_PIXEL');

  var mask = qa
    .bitwiseAnd(1 << 0).eq(0)
    .and(
      qa.bitwiseAnd(1 << 1).eq(0)
    )
    .and(
      qa.bitwiseAnd(1 << 3).eq(0)
    )
    .and(
      qa.bitwiseAnd(1 << 4).eq(0)
    )
    .and(
      qa.bitwiseAnd(1 << 5).eq(0)
    );

  var optical = image
    .select([
      'SR_B1',
      'SR_B2',
      'SR_B3',
      'SR_B4',
      'SR_B5',
      'SR_B7'
    ])
    .multiply(0.0000275)
    .add(-0.2);

  return optical
    .updateMask(mask)
    .copyProperties(
      image,
      image.propertyNames()
    );
}


// ============================================================================
// 6. LANDSAT 8 / 9 PREPROCESSING
// ============================================================================

function prepL89(image) {

  var qa = image.select('QA_PIXEL');

  var mask = qa
    .bitwiseAnd(1 << 0).eq(0)
    .and(
      qa.bitwiseAnd(1 << 1).eq(0)
    )
    .and(
      qa.bitwiseAnd(1 << 2).eq(0)
    )
    .and(
      qa.bitwiseAnd(1 << 3).eq(0)
    )
    .and(
      qa.bitwiseAnd(1 << 4).eq(0)
    )
    .and(
      qa.bitwiseAnd(1 << 5).eq(0)
    );

  var optical = image
    .select([
      'SR_B2',
      'SR_B3',
      'SR_B4',
      'SR_B5',
      'SR_B6',
      'SR_B7'
    ])
    .multiply(0.0000275)
    .add(-0.2);

  return optical
    .updateMask(mask)
    .copyProperties(
      image,
      image.propertyNames()
    );
}


// ============================================================================
// 7. LANDSAT 5 / 7 TRUE COLOUR
// ============================================================================
//
// RED   = B3
// GREEN = B2
// BLUE  = B1
// ============================================================================

function rgbL57(image) {

  return image.select(
    [
      'SR_B3',
      'SR_B2',
      'SR_B1'
    ],
    [
      'RED',
      'GREEN',
      'BLUE'
    ]
  );
}


// ============================================================================
// 8. LANDSAT 8 / 9 TRUE COLOUR
// ============================================================================
//
// RED   = B4
// GREEN = B3
// BLUE  = B2
// ============================================================================

function rgbL89(image) {

  return image.select(
    [
      'SR_B4',
      'SR_B3',
      'SR_B2'
    ],
    [
      'RED',
      'GREEN',
      'BLUE'
    ]
  );
}


// ============================================================================
// ============================================================================
// 9. 1995 — LANDSAT 5
// ============================================================================
// ============================================================================

var L5_1995 =
  ee.ImageCollection(
    'LANDSAT/LT05/C02/T1_L2'
  )
  .filterBounds(roi)
  .filterDate(
    '1995-01-01',
    '1996-01-01'
  )
  .filter(
    ee.Filter.lte(
      'CLOUD_COVER',
      MAX_CLOUD
    )
  )
  .map(prepL57)
  .map(drySeason);


print('==========================================');
print('1995 TRUE COLOUR');
print('==========================================');

print(
  '1995 scene count:',
  L5_1995.size()
);

print(
  '1995 dates:',
  L5_1995.aggregate_array(
    'DATE_ACQUIRED'
  )
);

print(
  '1995 cloud cover:',
  L5_1995.aggregate_array(
    'CLOUD_COVER'
  )
);


// ============================================================================
// 10. 1995 RGB
// ============================================================================

var RGB_1995 =
  L5_1995
    .map(rgbL57)
    .median()
    .clip(roi);


Map.addLayer(
  RGB_1995,
  RGB_VIS,
  '1995 True Colour',
  true
);


// ============================================================================
// ============================================================================
// 11. 2005 — LANDSAT 7
// ============================================================================
// ============================================================================

var L7_2005 =
  ee.ImageCollection(
    'LANDSAT/LE07/C02/T1_L2'
  )
  .filterBounds(roi)
  .filterDate(
    '2005-01-01',
    '2006-01-01'
  )
  .filter(
    ee.Filter.lte(
      'CLOUD_COVER',
      MAX_CLOUD
    )
  )
  .map(prepL57)
  .map(drySeason);


print('==========================================');
print('2005 TRUE COLOUR');
print('==========================================');

print(
  '2005 scene count:',
  L7_2005.size()
);

print(
  '2005 dates:',
  L7_2005.aggregate_array(
    'DATE_ACQUIRED'
  )
);

print(
  '2005 cloud cover:',
  L7_2005.aggregate_array(
    'CLOUD_COVER'
  )
);


// ============================================================================
// 12. 2004 + 2006 ADJACENT IMAGERY
// ============================================================================

var L7_ADJACENT =
  ee.ImageCollection(
    'LANDSAT/LE07/C02/T1_L2'
  )
  .filterBounds(roi)
  .filter(
    ee.Filter.or(
      ee.Filter.date(
        '2004-01-01',
        '2005-01-01'
      ),
      ee.Filter.date(
        '2006-01-01',
        '2007-01-01'
      )
    )
  )
  .filter(
    ee.Filter.lte(
      'CLOUD_COVER',
      MAX_CLOUD
    )
  )
  .map(prepL57)
  .map(drySeason);


print(
  '2004 + 2006 adjacent scene count:',
  L7_ADJACENT.size()
);

print(
  'Adjacent dates:',
  L7_ADJACENT.aggregate_array(
    'DATE_ACQUIRED'
  )
);


// ============================================================================
// 13. CREATE ADJACENT RGB FALLBACK
// ============================================================================

var adjacentRGBFallback =
  L7_ADJACENT
    .map(rgbL57)
    .median()
    .clip(roi);


// ============================================================================
// 14. REPAIR 2005 RGB ONLY
// ============================================================================
//
// THIS IS THE IMPORTANT FIX.
//
// We convert each 2005 image to RGB FIRST.
//
// Therefore:
//
// 2005 image = 3 bands
// reference   = 3 bands
//
// unmask() can now safely fill the SLC-off gaps.
//
// Original valid pixels remain unchanged.
// ============================================================================

function repair2005RGB(image) {

  var rgb =
    rgbL57(image);

  var month =
    ee.Date(
      image.get('system:time_start')
    ).get('month');


  // ----------------------------------------------------------
  // Find adjacent imagery from the SAME MONTH
  // ----------------------------------------------------------

  var sameMonth =
    L7_ADJACENT.filter(
      ee.Filter.calendarRange(
        month,
        month,
        'month'
      )
    );


  // ----------------------------------------------------------
  // Same-month RGB reference
  // ----------------------------------------------------------

  var sameMonthRGB =
    sameMonth
      .map(rgbL57)
      .median();


  // ----------------------------------------------------------
  // Use same-month reference first.
  // If unavailable, use general adjacent dry-season RGB.
  // ----------------------------------------------------------

  var reference =
    sameMonthRGB.unmask(
      adjacentRGBFallback
    );


  // ----------------------------------------------------------
  // FILL ONLY THE MISSING 2005 PIXELS
  // ----------------------------------------------------------

  var repaired =
    rgb.unmask(
      reference
    );


  return repaired
    .copyProperties(
      image,
      image.propertyNames()
    );
}


// ============================================================================
// 15. APPLY 2005 RGB REPAIR
// ============================================================================

var L7_2005_REPAIRED_RGB =
  L7_2005.map(
    repair2005RGB
  );


print(
  '2005 repaired RGB scene count:',
  L7_2005_REPAIRED_RGB.size()
);


// ============================================================================
// 16. 2005 REPAIRED RGB MEDIAN
// ============================================================================

var RGB_2005_raw =
  L7_2005_REPAIRED_RGB
    .median()
    .clip(roi);


// ============================================================================
// 17. VERY LIGHT SMOOTHING
// ============================================================================
//
// Only one-pixel radius.
// This is for the final visual product.
// It reduces harsh residual strip edges without
// heavily blurring the lake boundary.
//
// The raw repaired version is also kept for comparison.
// ============================================================================

var RGB_2005 =
  RGB_2005_raw
    .focal_mean({
      radius: 1,
      kernelType: 'square',
      units: 'pixels'
    })
    .clip(roi);


// ============================================================================
// 18. DISPLAY 2005
// ============================================================================

Map.addLayer(
  RGB_2005,
  RGB_VIS,
  '2005 True Colour — REPAIRED',
  true
);

Map.addLayer(
  RGB_2005_raw,
  RGB_VIS,
  '2005 True Colour — RAW REPAIRED',
  false
);


// ============================================================================
// ============================================================================
// 19. 2015 — LANDSAT 8
// ============================================================================
// ============================================================================

var L8_2015 =
  ee.ImageCollection(
    'LANDSAT/LC08/C02/T1_L2'
  )
  .filterBounds(roi)
  .filterDate(
    '2015-01-01',
    '2016-01-01'
  )
  .filter(
    ee.Filter.lte(
      'CLOUD_COVER',
      MAX_CLOUD
    )
  )
  .map(prepL89)
  .map(drySeason);


print('==========================================');
print('2015 TRUE COLOUR');
print('==========================================');

print(
  '2015 scene count:',
  L8_2015.size()
);

print(
  '2015 dates:',
  L8_2015.aggregate_array(
    'DATE_ACQUIRED'
  )
);

print(
  '2015 cloud cover:',
  L8_2015.aggregate_array(
    'CLOUD_COVER'
  )
);


// ============================================================================
// 20. 2015 RGB
// ============================================================================

var RGB_2015 =
  L8_2015
    .map(rgbL89)
    .median()
    .clip(roi);


Map.addLayer(
  RGB_2015,
  RGB_VIS,
  '2015 True Colour',
  true
);


// ============================================================================
// ============================================================================
// 21. 2025 — LANDSAT 8
// ============================================================================
// ============================================================================

var L8_2025 =
  ee.ImageCollection(
    'LANDSAT/LC08/C02/T1_L2'
  )
  .filterBounds(roi)
  .filterDate(
    '2025-01-01',
    '2026-01-01'
  )
  .filter(
    ee.Filter.lte(
      'CLOUD_COVER',
      MAX_CLOUD
    )
  )
  .map(prepL89)
  .map(drySeason);


// ============================================================================
// 22. 2025 — LANDSAT 9
// ============================================================================

var L9_2025 =
  ee.ImageCollection(
    'LANDSAT/LC09/C02/T1_L2'
  )
  .filterBounds(roi)
  .filterDate(
    '2025-01-01',
    '2026-01-01'
  )
  .filter(
    ee.Filter.lte(
      'CLOUD_COVER',
      MAX_CLOUD
    )
  )
  .map(prepL89)
  .map(drySeason);


// ============================================================================
// 23. MERGE 2025
// ============================================================================

var L89_2025 =
  L8_2025.merge(
    L9_2025
  );


print('==========================================');
print('2025 TRUE COLOUR');
print('==========================================');

print(
  '2025 Landsat 8 scenes:',
  L8_2025.size()
);

print(
  '2025 Landsat 9 scenes:',
  L9_2025.size()
);

print(
  '2025 total scenes:',
  L89_2025.size()
);

print(
  '2025 dates:',
  L89_2025.aggregate_array(
    'DATE_ACQUIRED'
  )
);

print(
  '2025 cloud cover:',
  L89_2025.aggregate_array(
    'CLOUD_COVER'
  )
);


// ============================================================================
// 24. 2025 RGB
// ============================================================================

var RGB_2025 =
  L89_2025
    .map(rgbL89)
    .median()
    .clip(roi);


Map.addLayer(
  RGB_2025,
  RGB_VIS,
  '2025 True Colour',
  true
);


// ============================================================================
// ============================================================================
// 25. OBSERVATION COUNT — OPTIONAL QC
// ============================================================================
// ============================================================================

var count1995 =
  L5_1995
    .select('SR_B3')
    .count()
    .clip(roi);

var count2005 =
  L7_2005
    .select('SR_B3')
    .count()
    .clip(roi);

var count2015 =
  L8_2015
    .select('SR_B4')
    .count()
    .clip(roi);

var count2025 =
  L89_2025
    .select('SR_B4')
    .count()
    .clip(roi);


Map.addLayer(
  count1995,
  {
    min: 0,
    max: 10
  },
  '1995 Observation Count',
  false
);

Map.addLayer(
  count2005,
  {
    min: 0,
    max: 15
  },
  '2005 Observation Count',
  false
);

Map.addLayer(
  count2015,
  {
    min: 0,
    max: 10
  },
  '2015 Observation Count',
  false
);

Map.addLayer(
  count2025,
  {
    min: 0,
    max: 15
  },
  '2025 Observation Count',
  false
);


// ============================================================================
// ============================================================================
// 26. FINAL EXPORTS
// ============================================================================
// ============================================================================


// ----------------------------------------------------------------------------
// 1995
// ----------------------------------------------------------------------------

Export.image.toDrive({

  image: RGB_1995,

  description:
    'OlBolossat_TrueColor_1995',

  folder:
    'OlBolossat_TrueColor',

  fileNamePrefix:
    'OlBolossat_TrueColor_1995',

  region:
    roi,

  scale:
    SCALE,

  crs:
    CRS,

  maxPixels:
    1e13
});


// ----------------------------------------------------------------------------
// 2005 REPAIRED
// ----------------------------------------------------------------------------

Export.image.toDrive({

  image: RGB_2005,

  description:
    'OlBolossat_TrueColor_2005_Repaired',

  folder:
    'OlBolossat_TrueColor',

  fileNamePrefix:
    'OlBolossat_TrueColor_2005_Repaired',

  region:
    roi,

  scale:
    SCALE,

  crs:
    CRS,

  maxPixels:
    1e13
});


// ----------------------------------------------------------------------------
// 2015
// ----------------------------------------------------------------------------

Export.image.toDrive({

  image: RGB_2015,

  description:
    'OlBolossat_TrueColor_2015',

  folder:
    'OlBolossat_TrueColor',

  fileNamePrefix:
    'OlBolossat_TrueColor_2015',

  region:
    roi,

  scale:
    SCALE,

  crs:
    CRS,

  maxPixels:
    1e13
});


// ----------------------------------------------------------------------------
// 2025
// ----------------------------------------------------------------------------

Export.image.toDrive({

  image: RGB_2025,

  description:
    'OlBolossat_TrueColor_2025',

  folder:
    'OlBolossat_TrueColor',

  fileNamePrefix:
    'OlBolossat_TrueColor_2025',

  region:
    roi,

  scale:
    SCALE,

  crs:
    CRS,

  maxPixels:
    1e13
});


// ============================================================================
// 27. FINAL REPORT
// ============================================================================

print('================================================');
print('FINAL TRUE-COLOUR PRODUCTS');
print('================================================');

print(
  '1995 scenes:',
  L5_1995.size()
);

print(
  '2005 scenes:',
  L7_2005.size()
);

print(
  '2005 adjacent scenes:',
  L7_ADJACENT.size()
);

print(
  '2015 scenes:',
  L8_2015.size()
);

print(
  '2025 Landsat 8:',
  L8_2025.size()
);

print(
  '2025 Landsat 9:',
  L9_2025.size()
);

print(
  '2025 total:',
  L89_2025.size()
);

print('================================================');
print('Dry season = January-May + October-December');
print('Cloud cover <= 20%');
print('Resolution = 30 m');
print('CRS = EPSG:4326');
print('2005 = same-month adjacent-year SLC repair');
print('================================================');