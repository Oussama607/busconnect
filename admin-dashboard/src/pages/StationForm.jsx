"use client"

import { useState } from "react"
import GoogleMapPicker from "../app/components/GoogleMapPicker"

// Import des icônes MUI
import LocationOnIcon from "@mui/icons-material/LocationOn"
import CloseIcon from "@mui/icons-material/Close"
import SaveIcon from "@mui/icons-material/Save"

const StationForm = ({ open, onClose, currentStation, onInputChange, onSave, lignes, onMapPositionSelect }) => {
  const [geoLoading, setGeoLoading] = useState(false)
  const [geoError, setGeoError] = useState(null)
  const [mapLoaded, setMapLoaded] = useState(false)

  // Position par défaut fixe
  const DEFAULT_POSITION = {
    lat: 33.882972897667436,
    lng: 10.09044349160255,
  }

  // Fonction appelée lorsque la carte est chargée
  const handleMapLoaded = () => {
    setMapLoaded(true)
  }

  // Quand la position est mise à jour par la carte
  const handlePositionSelect = (newPosition) => {
    onMapPositionSelect(newPosition)
  }

  // Options pour le statut de la station
  const statusOptions = [
    { value: "active", label: "Active" },
    { value: "inactive", label: "Inactive" },
    { value: "en maintenance", label: "En Maintenance" },
  ]

  // Si currentStation est null, on retourne null
  if (!currentStation) return null

  // Déterminer la position initiale
  const initialPosition = {
    lat: currentStation.position?.coordinates?.[1] || DEFAULT_POSITION.lat,
    lng: currentStation.position?.coordinates?.[0] || DEFAULT_POSITION.lng,
  }

  if (!open) return null

  return (
    <div className="modal-overlay">
      <div className="modal-container large">
        <div className="modal-header">
          <h2>
            <LocationOnIcon />
            {currentStation._id ? "Modifier la Station" : "Ajouter une Nouvelle Station"}
          </h2>
          <button className="close-button" onClick={onClose}>
            <CloseIcon />
          </button>
        </div>

        <div className="modal-body">
          <div className="form-row">
            {/* Colonne gauche - Informations de la station */}
            <div className="form-group">
              <h3>Informations générales</h3>
              <div className="form-group">
                <label htmlFor="nom">Nom de la station</label>
                <input id="nom" type="text" value={currentStation.nom || ""} onChange={onInputChange("nom")} required />
              </div>

              <div className="form-group">
                <label htmlFor="code">Code de la station</label>
                <input
                  id="code"
                  type="text"
                  value={currentStation.code || ""}
                  onChange={(e) => {
                    // N'accepter que les chiffres
                    const value = e.target.value.replace(/[^0-9]/g, "")
                    if (value.length <= 5) {
                      // Maximum 5 chiffres
                      onInputChange("code")({ target: { value } })
                    }
                  }}
                  required
                  maxLength="5"
                  className={currentStation.code && !/^[0-9]{2,5}$/.test(currentStation.code) ? "error-input" : ""}
                />
                {currentStation.code && !/^[0-9]{2,5}$/.test(currentStation.code) && (
                  <div className="field-error">Code doit contenir entre 2 et 5 chiffres</div>
                )}
                <div className="form-hint">Code entre 2 et 5 chiffres</div>
              </div>

              <div className="form-group">
                <label htmlFor="adresse">Adresse</label>
                <input
                  id="adresse"
                  type="text"
                  value={currentStation.adresse || ""}
                  onChange={onInputChange("adresse")}
                  required
                />
              </div>

              <div className="form-group">
                <label htmlFor="ligne">Ligne associée</label>
                <select id="ligne" value={currentStation.ligne_id || ""} onChange={onInputChange("ligne_id")} required>
                  <option value="" disabled>
                    Sélectionnez une ligne
                  </option>
                  {lignes.map((ligne) => (
                    <option key={ligne._id} value={ligne._id}>
                      {ligne.nom}
                    </option>
                  ))}
                </select>
              </div>

              <div className="form-group">
                <label htmlFor="statut">Statut</label>
                <select id="statut" value={currentStation.statut || "active"} onChange={onInputChange("statut")}>
                  {statusOptions.map((option) => (
                    <option key={option.value} value={option.value}>
                      {option.label}
                    </option>
                  ))}
                </select>
              </div>

              <h3>Coordonnées GPS</h3>

              <div className="form-row">
                <div className="form-group">
                  <label htmlFor="latitude">Latitude</label>
                  <input
                    id="latitude"
                    type="number"
                    step="0.000001"
                    min="-90"
                    max="90"
                    value={currentStation.position?.coordinates?.[1] || 0}
                    onChange={onInputChange("latitude")}
                    required
                  />
                </div>
                <div className="form-group">
                  <label htmlFor="longitude">Longitude</label>
                  <input
                    id="longitude"
                    type="number"
                    step="0.000001"
                    min="-180"
                    max="180"
                    value={currentStation.position?.coordinates?.[0] || 0}
                    onChange={onInputChange("longitude")}
                    required
                  />
                </div>
              </div>
              <div className="form-hint">Vous pouvez sélectionner l'emplacement directement sur la carte →</div>
            </div>

            {/* Colonne droite - Carte */}
            <div className="form-group">
              <h3>Position sur la carte</h3>

              <div className="map-container">
                <GoogleMapPicker
                  onPositionSelect={handlePositionSelect}
                  initialPosition={initialPosition}
                  // @ts-ignore
                  useCurrentLocation={false}
                  height="400px"
                  zoom={16}
                  onLoad={handleMapLoaded}
                />

                {!mapLoaded && <div className="loading-spinner"></div>}
              </div>

              <div className="form-hint">Cliquez sur la carte pour définir la position exacte de la station</div>
            </div>
          </div>
        </div>

        <div className="modal-footer">
          <button className="cancel-button" onClick={onClose}>
            Annuler
          </button>
          <button className="submit-button" onClick={onSave}>
            <SaveIcon />
            {currentStation._id ? "Mettre à jour" : "Enregistrer"}
          </button>
        </div>
      </div>
    </div>
  )
}

export default StationForm
