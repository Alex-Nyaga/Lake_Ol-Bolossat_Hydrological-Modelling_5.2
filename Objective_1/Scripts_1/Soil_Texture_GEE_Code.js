// Ol Bolossat Basin
var basin = ee.FeatureCollection(
  'projects/iita-501111/assets/Basin_Boundary_olb'
);

var basinGeometry = basin.geometry();

Map.centerObject(basin, 10);

Map.addLayer(
  basin,
  {color: 'black'},
  'Ol Bolossat Basin'
);


// CHIRPS daily rainfall
var chirps = ee.ImageCollection(
  'UCSB-CHG/CHIRPS/DAILY'
).select('precipitation');


// Years
var years = [1995, 2005, 2015, 2025];


// Function to calculate JFM rainfall
function getJFM(year) {

  var startDate = ee.Date.fromYMD(
    year,
    1,
    1
  );

  var endDate = ee.Date.fromYMD(
    year,
    4,
    1
  );


  // Select January, February and March
  var jfmCollection = chirps
    .filterDate(
      startDate,
      endDate
    );


  // Print number of available daily images
  print(
    'CHIRPS daily images - ' + year,
    jfmCollection.size()
  );


  // Sum daily rainfall
  var jfmRainfall = jfmCollection
    .sum()
    .rename('Rainfall_mm')
    .clip(basinGeometry);


  // Print rainfall image
  print(
    'JFM rainfall image - ' + year,
    jfmRainfall
  );


  return jfmRainfall
    .set('year', year)
    .set('season', 'JFM');
}


// Calculate JFM rainfall
var rainfall1995 = getJFM(1995);

var rainfall2005 = getJFM(2005);

var rainfall2015 = getJFM(2015);

var rainfall2025 = getJFM(2025);


// Visualization
var rainfallVis = {
  min: 0,
  max: 400,
  palette: [
    'ffffcc',
    'c7e9b4',
    '7fcdbb',
    '41b6c4',
    '2c7fb8',
    '253494'
  ]
};


// Display 1995
Map.addLayer(
  rainfall1995,
  rainfallVis,
  'JFM Rainfall 1995',
  true
);


// Display 2005
Map.addLayer(
  rainfall2005,
  rainfallVis,
  'JFM Rainfall 2005',
  false
);


// Display 2015
Map.addLayer(
  rainfall2015,
  rainfallVis,
  'JFM Rainfall 2015',
  false
);


// Display 2025
Map.addLayer(
  rainfall2025,
  rainfallVis,
  'JFM Rainfall 2025',
  false
);


// Basin statistics
function getStatistics(image, year) {

  var stats = image.reduceRegion({

    reducer: ee.Reducer.mean()
      .combine({
        reducer2: ee.Reducer.min(),
        sharedInputs: true
      })
      .combine({
        reducer2: ee.Reducer.max(),
        sharedInputs: true
      })
      .combine({
        reducer2: ee.Reducer.stdDev(),
        sharedInputs: true
      }),

    geometry: basinGeometry,

    scale: 5566,

    maxPixels: 1e13
  });


  print(
    'JFM Rainfall Statistics - ' + year,
    stats
  );
}


// Calculate statistics
getStatistics(
  rainfall1995,
  1995
);

getStatistics(
  rainfall2005,
  2005
);

getStatistics(
  rainfall2015,
  2015
);

getStatistics(
  rainfall2025,
  2025
);


// Export function
function exportRainfall(image, year) {

  Export.image.toDrive({

    image: image.toFloat(),

    description:
      'OlBolossat_JFM_Rainfall_' + year,

    folder:
      'OlBolossat_Rainfall',

    fileNamePrefix:
      'OlBolossat_JFM_Rainfall_' + year,

    region:
      basinGeometry,

    scale:
      5566,

    crs:
      'EPSG:4326',

    maxPixels:
      1e13,

    fileFormat:
      'GeoTIFF'
  });
}


// Export 1995
exportRainfall(
  rainfall1995,
  1995
);


// Export 2005
exportRainfall(
  rainfall2005,
  2005
);


// Export 2015
exportRainfall(
  rainfall2015,
  2015
);


// Export 2025
exportRainfall(
  rainfall2025,
  2025
);