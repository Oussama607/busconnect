import axios from "axios"
import { getApiUrl } from "./config"

const validateMatricule = (matricule) => /^[A-Z0-9]{6,10}$/.test(matricule)

export const getBuses = async () => {
  try {
    const response = await axios.get(getApiUrl("BUS"), {
      params: { populate: "station_depart,station_arrivee,trajet" },
    })

    return response.data.map((bus) => ({
      ...bus,
      station_depart: bus.station_depart?.nom || "N/A",
      station_arrivee: bus.station_arrivee?.nom || "N/A",
      trajet: bus.trajet ? bus.trajet.map(station => {
        // Si la station est déjà un objet avec un nom, retourner le nom
        if (station && typeof station === 'object' && station.nom) {
          return station.nom;
        }
        
        // Si c'est une chaîne qui n'est pas "Station inconnue", la retourner
        if (typeof station === 'string' && station !== "Station inconnue") {
          return station;
        }
        
        // Sinon, utiliser le code ou l'ID si disponible
        if (station && typeof station === 'object') {
          if (station.code) return `Station ${station.code}`;
          if (station._id) return `Station ${station._id}`;
        }
        
        return "Station inconnue";
      }) : []
    }))
  } catch (error) {
    console.error("Erreur récupération bus:", error.response?.data || error.message)
    throw error
  }
}

// Fonction helper pour formater le trajet
const formatTrajet = (trajet) => {
  if (!trajet || !Array.isArray(trajet)) return [];
  
  return trajet.map(station => {
    // Si la station est déjà une chaîne (nom de station), la retourner
    if (typeof station === 'string' && station !== "Station inconnue") {
      return station;
    }
    
    // Si c'est un objet avec un nom, utiliser le nom
    if (station && typeof station === 'object') {
      // Vérifier si la station a un nom
      if (station.nom) {
        return station.nom;
      }
      
      // Si station n'a pas de nom mais a un code, utiliser le code
      if (station.code) {
        return `Station ${station.code}`;
      }
      
      // Si pas de nom ni de code, mais un ID, utiliser l'ID
      if (station._id || station.id) {
        return `Station ${station._id || station.id}`;
      }
    }
    
    // Fallback si on ne peut pas déterminer le nom de la station
    return "Station inconnue";
  });
};

// Fonction helper pour extraire les IDs du trajet
const extractTrajetIds = (trajet) => {
  console.log("Type de trajet:", typeof trajet)
  console.log("Valeur de trajet:", trajet)

  if (!trajet) return []

  // Si trajet est déjà un tableau d'IDs (chaînes), le retourner tel quel
  if (Array.isArray(trajet) && trajet.length > 0 && typeof trajet[0] === "string") {
    console.log("Trajet est un tableau de chaînes")
    return trajet
  }

  // Si trajet est un tableau d'objets avec des IDs, extraire les IDs
  if (Array.isArray(trajet) && trajet.length > 0 && typeof trajet[0] === "object") {
    console.log("Trajet est un tableau d'objets")
    return trajet.map((station) => station.id || station._id)
  }

  // Si trajet est une chaîne, essayer de la parser comme JSON
  if (typeof trajet === "string") {
    console.log("Trajet est une chaîne")

    // Cas spécifique: la chaîne ressemble à celle de l'erreur
    if (trajet.includes("id:") && trajet.includes("nom:") && trajet.includes("code:")) {
      console.log("Trajet est une chaîne formatée spécifiquement")

      // Extraire les IDs à l'aide d'une expression régulière
      const idRegex = /id: ['"]([^'"]+)['"]/g
      const ids = []
      let match

      while ((match = idRegex.exec(trajet)) !== null) {
        ids.push(match[1])
      }

      console.log("IDs extraits:", ids)
      return ids
    }

    try {
      const parsed = JSON.parse(trajet)
      if (Array.isArray(parsed)) {
        console.log("Trajet a été parsé avec succès en tableau")
        return parsed.map((station) => station.id || station._id)
      }
    } catch (e) {
      console.error("Erreur lors du parsing du trajet:", e)

      // Tentative de nettoyage et de parsing
      try {
        // Nettoyer la chaîne pour la rendre compatible JSON
        const cleanedString = trajet
          .replace(/\n/g, "")
          .replace(/\s+/g, " ")
          .replace(/'/g, '"')
          .replace(/(\w+):/g, '"$1":')

        console.log("Chaîne nettoyée:", cleanedString)

        const parsed = JSON.parse(cleanedString)
        if (Array.isArray(parsed)) {
          console.log("Trajet nettoyé a été parsé avec succès en tableau")
          return parsed.map((station) => station.id || station._id)
        }
      } catch (e2) {
        console.error("Erreur lors du parsing du trajet nettoyé:", e2)
      }
    }
  }

  return []
}

export const createBus = async (busData) => {
  const apiUrl = getApiUrl("BUS")
  console.log("Attempting to create bus at:", apiUrl)

  if (!validateMatricule(busData.matricule)) {
    throw new Error("Matricule invalide (format: 6 à 10 caractères alphanumériques en majuscules)")
  }

  // Extraire les IDs du trajet si nécessaire
  const trajetIds = busData.trajet ? extractTrajetIds(busData.trajet) : []
  console.log("IDs du trajet extraits:", trajetIds)

  // Préparer les données dans le format attendu par l'API
  const formattedData = {
    numero: busData.numero,
    matricule: busData.matricule.toUpperCase(),
    capacite: Number.parseInt(busData.capacite),
    type: busData.type || "grand bus",
    statut: busData.statut || "disponible",
    station_depart: busData.station_depart || null,
    station_arrivee: busData.station_arrivee || null,
    trajet: trajetIds, 
  }

  // Log des données formatées pour le débogage
  console.log("Données formatées pour création:", JSON.stringify(formattedData))

  try {
    const response = await axios.post(apiUrl, formattedData, {
      timeout: 10000,
      headers: {
        "Content-Type": "application/json",
      },
    })
    console.log("Réponse de création:", response.data)
    return response.data
  } catch (error) {
    console.error("Full error details:", error)

    // Améliorer la gestion des erreurs
    if (error.code === "ECONNABORTED") {
      throw new Error("La requête a pris trop de temps. Veuillez vérifier votre connexion et réessayer.")
    } else if (!error.response && error.request) {
      throw new Error("Impossible de se connecter au serveur. Vérifiez votre connexion internet.")
    } else if (error.response) {
      // The request was made and the server responded with a status code
      console.error("Response data:", error.response.data)
      console.error("Response status:", error.response.status)

      if (error.response.status === 400) {
        const errorMsg = error.response.data.message || error.response.data.error || "Vérifiez les informations saisies"
        throw new Error("Données invalides: " + errorMsg)
      } else if (error.response.status === 409) {
        throw new Error("Ce matricule ou numéro de bus existe déjà")
      } else {
        throw new Error("Erreur serveur: " + (error.response.data.message || error.message))
      }
    } else {
      throw new Error("Erreur lors de la création du bus: " + error.message)
    }
  }
}

export const updateBus = async (id, busData) => {
  try {
    // Récupérer les détails actuels du bus pour conserver le matricule original
    let currentBus
    try {
      currentBus = await getBusDetails(id)
    } catch (detailsError) {
      console.error("Erreur lors de la récupération des détails du bus:", detailsError)
      throw new Error("Impossible de récupérer les détails du bus. Veuillez réessayer.")
    }

    // Créer un nouvel objet sans le matricule fourni (pour éviter toute tentative de modification)
    const { matricule, ...updateData } = busData

    // Si un matricule différent a été fourni, avertir dans la console
    if (matricule && matricule !== currentBus.matricule) {
      console.warn("Tentative de modification du matricule ignorée. Le matricule ne peut pas être modifié.")
    }

    // Extraire les IDs du trajet si nécessaire
    const trajetIds = updateData.trajet ? extractTrajetIds(updateData.trajet) : []
    console.log("IDs du trajet extraits pour mise à jour:", trajetIds)

    // Préparer les données dans le format attendu par l'API
    const formattedData = {
      ...updateData,
      // Utiliser toujours le matricule original
      matricule: currentBus.matricule,
      // S'assurer que les valeurs numériques sont bien des nombres
      capacite: Number.parseInt(updateData.capacite),
      // Utiliser les IDs extraits du trajet ou conserver l'existant si vide
      trajet: trajetIds.length > 0 ? trajetIds : currentBus.trajet ? extractTrajetIds(currentBus.trajet) : [],
      // Conserver la valeur de ligne_id
    }

    // Log des données formatées pour le débogage
    console.log("Données formatées pour mise à jour:", JSON.stringify(formattedData))

    const response = await axios.put(`${getApiUrl("BUS")}/${id}`, formattedData, {
      timeout: 10000,
      headers: {
        "Content-Type": "application/json",
      },
    })

    console.log("Réponse de mise à jour:", response.data)
    return response.data
  } catch (error) {
    console.error("Erreur mise à jour bus:", error.response?.data || error.message)

    // Améliorer la gestion des erreurs
    if (error.code === "ECONNABORTED") {
      throw new Error("La requête a pris trop de temps. Veuillez vérifier votre connexion et réessayer.")
    } else if (!error.response && error.request) {
      throw new Error("Impossible de se connecter au serveur. Vérifiez votre connexion internet.")
    } else if (error.response) {
      if (error.response.status === 400) {
        const errorMsg = error.response.data.message || error.response.data.error || "Vérifiez les informations saisies"
        throw new Error("Données invalides: " + errorMsg)
      } else if (error.response.status === 404) {
        throw new Error("Bus introuvable. Il a peut-être été supprimé.")
      } else {
        throw new Error("Erreur serveur: " + (error.response.data.message || error.message))
      }
    } else {
      throw new Error("Erreur lors de la mise à jour du bus: " + error.message)
    }
  }
}

export const getBusDetails = async (id) => {
  try {
    const response = await axios.get(`${getApiUrl("BUS")}/${id}`, {
      params: { populate: "station_depart,station_arrivee,trajet" },
      timeout: 10000,
    })

    return {
      ...response.data,
      trajet:
        response.data.trajet?.map((station) => ({
          id: station._id,
          nom: station.nom,
          code: station.code,
        })) || [],
    }
  } catch (error) {
    console.error("Erreur détails bus:", error.response?.data || error.message)

    if (error.code === "ECONNABORTED") {
      throw new Error("La requête a pris trop de temps. Veuillez vérifier votre connexion et réessayer.")
    } else if (!error.response && error.request) {
      throw new Error("Impossible de se connecter au serveur. Vérifiez votre connexion internet.")
    } else if (error.response && error.response.status === 404) {
      throw new Error("Bus introuvable. Il a peut-être été supprimé.")
    } else {
      throw new Error("Erreur lors de la récupération des détails du bus: " + error.message)
    }
  }
}

export const deleteBus = async (id) => {
  try {
    const response = await axios.delete(`${getApiUrl("BUS")}/${id}`)
    return response.data
  } catch (error) {
    console.error("Erreur suppression bus:", error.response?.data || error.message)
    throw error
  }
}

// Méthode pour ajouter une station au trajet
export const addStationToTrajet = async (busId, stationId) => {
  try {
    console.log(`Tentative d'ajout de la station ${stationId} au bus ${busId}`)

    // Vérifier que les paramètres sont valides
    if (!busId || !stationId) {
      throw new Error("ID du bus ou de la station manquant")
    }

    // Récupérer les détails actuels du bus
    const currentBus = await getBusDetails(busId)
    
    // Vérifier si la station est déjà dans le trajet
    if (currentBus.trajet.some(station => (station.id === stationId || station._id === stationId))) {
      throw new Error("Cette station fait déjà partie du trajet")
    }
    
    // Ajouter la station au trajet existant
    const updatedTrajet = [...currentBus.trajet.map(station => station.id || station._id), stationId]
    
    console.log("Trajet mis à jour:", updatedTrajet)
    
    // Mettre à jour le bus avec le nouveau trajet
    const response = await axios.put(`${getApiUrl("BUS")}/${busId}`, {
      trajet: updatedTrajet,
    }, {
      timeout: 15000,
      headers: {
        "Content-Type": "application/json",
      }
    })

    console.log("Réponse de l'API:", response.data)
    return response.data
  } catch (error) {
    console.error("Erreur détaillée lors de l'ajout de la station:", error)

    // Améliorer la gestion des erreurs
    if (error.code === "ECONNABORTED") {
      throw new Error("La requête a pris trop de temps. Veuillez vérifier votre connexion et réessayer.")
    } else if (!error.response && error.request) {
      throw new Error("Impossible de se connecter au serveur. Vérifiez votre connexion internet.")
    } else if (error.response) {
      const statusCode = error.response.status
      const errorData = error.response.data

      console.error(`Erreur ${statusCode}:`, errorData)

      if (statusCode === 400) {
        throw new Error(
          `Données invalides: ${errorData.message || errorData.error || "Vérifiez les informations saisies"}`,
        )
      } else if (statusCode === 404) {
        throw new Error("Bus ou station introuvable.")
      } else if (statusCode === 409) {
        throw new Error("Cette station fait déjà partie du trajet.")
      } else {
        throw new Error(`Erreur serveur (${statusCode}): ${errorData.message || error.message}`)
      }
    } else {
      throw new Error(`Erreur lors de l'ajout de la station: ${error.message}`)
    }
  }
}

// Méthode pour retirer une station du trajet
export const removeStationFromTrajet = async (busId, stationId) => {
  try {
    console.log(`Tentative de suppression de la station ${stationId} du bus ${busId}`)

    // Vérifier que les paramètres sont valides
    if (!busId || !stationId) {
      throw new Error("ID du bus ou de la station manquant")
    }

    // Récupérer les détails actuels du bus
    const currentBus = await getBusDetails(busId)
    
    // Vérifier si la station est dans le trajet
    if (!currentBus.trajet.some(station => (station.id === stationId || station._id === stationId))) {
      throw new Error("Cette station ne fait pas partie du trajet")
    }
    
    // Retirer la station du trajet
    const updatedTrajet = currentBus.trajet
      .filter(station => (station.id !== stationId && station._id !== stationId))
      .map(station => station.id || station._id)
    
    console.log("Trajet mis à jour:", updatedTrajet)
    
    // Mettre à jour le bus avec le nouveau trajet
    const response = await axios.put(`${getApiUrl("BUS")}/${busId}`, {
      trajet: updatedTrajet,
    }, {
      timeout: 15000,
      headers: {
        "Content-Type": "application/json",
      }
    })

    console.log("Réponse de l'API:", response.data)
    return response.data
  } catch (error) {
    console.error("Erreur détaillée lors de la suppression de la station:", error)

    // Améliorer la gestion des erreurs
    if (error.code === "ECONNABORTED") {
      throw new Error("La requête a pris trop de temps. Veuillez vérifier votre connexion et réessayer.")
    } else if (!error.response && error.request) {
      throw new Error("Impossible de se connecter au serveur. Vérifiez votre connexion internet.")
    } else if (error.response) {
      const statusCode = error.response.status
      const errorData = error.response.data

      console.error(`Erreur ${statusCode}:`, errorData)

      if (statusCode === 400) {
        throw new Error(
          `Données invalides: ${errorData.message || errorData.error || "Vérifiez les informations saisies"}`,
        )
      } else if (statusCode === 404) {
        throw new Error("Bus ou station introuvable.")
      } else {
        throw new Error(`Erreur serveur (${statusCode}): ${errorData.message || error.message}`)
      }
    } else {
      throw new Error(`Erreur lors de la suppression de la station: ${error.message}`)
    }
  }
}