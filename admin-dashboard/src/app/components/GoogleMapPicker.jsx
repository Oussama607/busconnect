import React, { useState, useCallback, useEffect, useRef } from 'react';
import { GoogleMap, Marker, useJsApiLoader, StandaloneSearchBox } from '@react-google-maps/api';

// Configuration des clés API Google Maps
const API_KEY = 'VOTRE_CLE_GOOGLE_MAPS';

// Options avancées pour la carte
const mapOptions = {
  streetViewControl: false,
  mapTypeControl: true,
  mapTypeId: 'hybrid',
  zoomControl: true,
  fullscreenControl: true,
  clickableIcons: false,
  disableDefaultUI: false,
  mapTypeControlOptions: {
    style: 2,
    position: 1
  }
};

// Coordonnées par défaut fixées
const DEFAULT_POSITION = {
  lat: 33.882972897667436,
  lng: 10.09044349160255
};

const GoogleMapPicker = ({
  onPositionSelect,
  initialPosition = DEFAULT_POSITION,
  height = '400px',
  zoom = 15,
  readOnly = false,
  onLoad: onLoadCallback = null
}) => {
  const [position, setPosition] = useState(initialPosition);
  const [map, setMap] = useState(null);
  const [searchBox, setSearchBox] = useState(null);
  const [isFullscreen, setIsFullscreen] = useState(false);
  const mapContainerRef = useRef(null);
  const searchInputRef = useRef(null);

  // Chargement de l'API Google Maps
  const { isLoaded, loadError } = useJsApiLoader({
    id: 'google-map-script',
    googleMapsApiKey: API_KEY,
    libraries: ['places', 'geometry']
  });

  // Fonction pour retourner à la position par défaut
  const returnToDefaultPosition = useCallback(() => {
    console.log("Retour à la position par défaut:", DEFAULT_POSITION);
    
    setPosition(DEFAULT_POSITION);
    
    if (map) {
      map.panTo(DEFAULT_POSITION);
      map.setZoom(16);
    }
    
    if (onPositionSelect) {
      onPositionSelect(DEFAULT_POSITION);
    }
  }, [map, onPositionSelect]);

  // Gestionnaire de chargement de la carte
  const onMapLoad = useCallback((map) => {
    setMap(map);
    if (onLoadCallback) {
      onLoadCallback();
    }
  }, [onLoadCallback]);

  // Gestionnaire de clic sur la carte
  const onMapClick = useCallback((event) => {
    if (readOnly) return;
    
    const newPosition = {
      lat: event.latLng.lat(),
      lng: event.latLng.lng()
    };
    
    setPosition(newPosition);
    if (onPositionSelect) {
      onPositionSelect(newPosition);
    }
  }, [readOnly, onPositionSelect]);

  // Gestionnaire de chargement de la barre de recherche
  const onSearchBoxLoad = useCallback((ref) => {
    setSearchBox(ref);
  }, []);

  // Gestionnaire de changement de lieu dans la barre de recherche
  const onPlacesChanged = useCallback(() => {
    if (searchBox) {
      const places = searchBox.getPlaces();
      if (places && places.length > 0) {
        const place = places[0];
        if (place.geometry && place.geometry.location) {
          const newPosition = {
            lat: place.geometry.location.lat(),
            lng: place.geometry.location.lng()
          };
          
          setPosition(newPosition);
          if (map) {
            map.panTo(newPosition);
            map.setZoom(16);
          }
          if (onPositionSelect) {
            onPositionSelect(newPosition);
          }
        }
      }
    }
  }, [searchBox, map, onPositionSelect]);

  // Effet pour mettre à jour la position initiale
  useEffect(() => {
    if (initialPosition && map) {
      setPosition(initialPosition);
      map.panTo(initialPosition);
    }
  }, [initialPosition, map]);

  // Gestionnaire du mode plein écran
  const toggleFullscreen = useCallback(() => {
    setIsFullscreen(!isFullscreen);
  }, [isFullscreen]);

  if (loadError) {
    return (
      <div style={{ height, width: '100%', display: 'flex', justifyContent: 'center', alignItems: 'center', background: '#f5f5f5' }}>
        Erreur lors du chargement de Google Maps
      </div>
    );
  }

  if (!isLoaded) {
    return (
      <div style={{ height, width: '100%', display: 'flex', justifyContent: 'center', alignItems: 'center', background: '#f5f5f5' }}>
        Chargement de Google Maps...
      </div>
    );
  }

  return (
    <div 
      ref={mapContainerRef}
      style={{ 
        height: isFullscreen ? '100vh' : height, 
        width: '100%', 
        position: isFullscreen ? 'fixed' : 'relative',
        top: isFullscreen ? 0 : 'auto',
        left: isFullscreen ? 0 : 'auto',
        zIndex: isFullscreen ? 9999 : 'auto',
        backgroundColor: 'white'
      }}
    >
      {/* Barre de recherche d'adresse */}
      <div style={{
        position: 'absolute',
        top: '10px',
        left: '10px',
        zIndex: 1,
        width: 'calc(100% - 100px)',
        maxWidth: '300px'
      }}>
        <StandaloneSearchBox
          onLoad={onSearchBoxLoad}
          onPlacesChanged={onPlacesChanged}
        >
          <input
            ref={searchInputRef}
            type="text"
            placeholder="Rechercher une adresse ou un lieu..."
            style={{
              boxSizing: 'border-box',
              border: '1px solid #ccc',
              width: '100%',
              height: '40px',
              padding: '0 12px',
              borderRadius: '4px',
              boxShadow: '0 2px 6px rgba(0, 0, 0, 0.3)',
              fontSize: '14px',
              outline: 'none',
              textOverflow: 'ellipses'
            }}
          />
        </StandaloneSearchBox>
      </div>

      {/* Boutons de contrôle */}
      <div style={{
        position: 'absolute',
        top: '10px',
        right: '10px',
        display: 'flex',
        gap: '10px',
        zIndex: 1
      }}>
        {/* Bouton "Ma position" */}
        <button
          onClick={returnToDefaultPosition}
          style={{
            backgroundColor: 'white',
            border: '1px solid #ccc',
            borderRadius: '4px',
            padding: '8px 12px',
            boxShadow: '0 2px 4px rgba(0,0,0,0.2)',
            cursor: 'pointer',
            display: 'flex',
            alignItems: 'center',
            gap: '5px',
            fontSize: '12px',
            color: '#333'
          }}
          title="Retourner à ma position par défaut"
        >
          <svg viewBox="0 0 24 24" width="16" height="16" fill="#1e90ff">
            <path d="M12 8c-2.21 0-4 1.79-4 4s1.79 4 4 4 4-1.79 4-4-1.79-4-4-4zm8.94 3c-.46-4.17-3.77-7.48-7.94-7.94V1h-2v2.06C6.83 3.52 3.52 6.83 3.06 11H1v2h2.06c.46 4.17 3.77 7.48 7.94 7.94V23h2v-2.06c4.17-.46 7.48-3.77 7.94-7.94H23v-2h-2.06zM12 19c-3.87 0-7-3.13-7-7s3.13-7 7-7 7 3.13 7 7-3.13 7-7 7z"/>
          </svg>
          Ma position
        </button>

        {/* Bouton Plein écran */}
        <button
          onClick={toggleFullscreen}
          style={{
            backgroundColor: 'white',
            border: '1px solid #ccc',
            borderRadius: '4px',
            padding: '8px 12px',
            boxShadow: '0 2px 4px rgba(0,0,0,0.2)',
            cursor: 'pointer',
            display: 'flex',
            alignItems: 'center',
            gap: '5px',
            fontSize: '12px',
            color: '#333'
          }}
          title={isFullscreen ? "Quitter le mode plein écran" : "Ouvrir en plein écran"}
        >
          {isFullscreen ? (
            <>
              <svg viewBox="0 0 24 24" width="16" height="16" fill="#1e90ff">
                <path d="M5 16h3v3h2v-5H5v2zm3-8H5v2h5V5H8v3zm6 11h2v-3h3v-2h-5v5zm2-11V5h-2v5h5V8h-3z"/>
              </svg>
              Réduire
            </>
          ) : (
            <>
              <svg viewBox="0 0 24 24" width="16" height="16" fill="#1e90ff">
                <path d="M7 14H5v5h5v-2H7v-3zm-2-4h2V7h3V5H5v5zm12 7h-3v2h5v-5h-2v3zM14 5v2h3v3h2V5h-5z"/>
              </svg>
              Plein écran
            </>
          )}
        </button>
      </div>
      
      {/* Carte Google Maps */}
      <GoogleMap
        mapContainerStyle={{ width: '100%', height: '100%' }}
        center={position}
        zoom={zoom}
        options={mapOptions}
        onClick={onMapClick}
        onLoad={onMapLoad}
      >
        <Marker
          position={position}
          draggable={!readOnly}
          onDragEnd={(e) => {
            const newPosition = {
              lat: e.latLng.lat(),
              lng: e.latLng.lng()
            };
            setPosition(newPosition);
            if (onPositionSelect) {
              onPositionSelect(newPosition);
            }
          }}
        />
      </GoogleMap>
    </div>
  );
};

export default GoogleMapPicker;