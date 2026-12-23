import React, { useState, useEffect } from 'react';
import { 
  Box, Typography, Paper, Card, CardContent, 
  Divider, Chip, Avatar, Button, IconButton,
  List, ListItem, ListItemText, ListItemAvatar,
  TextField, CircularProgress, Alert, Tooltip,
  Badge, Grid, Snackbar, useTheme
} from '@mui/material';
import { 
  Email, Delete, Refresh, Check, FilterList,
  LightbulbOutlined, ErrorOutline, HelpOutline, MoreHoriz,
  Close, Search, AttachFile, Visibility, MarkEmailRead
} from '@mui/icons-material';
import { styled } from '@mui/material/styles';
import { format } from 'date-fns';
import { fr } from 'date-fns/locale';

// Import correct API function
import { getRecommandations, markAsRead, deleteRecommandation } from '../api/recommandations';

// Styled components
const StyledCard = styled(Card)(({ theme }) => ({
  height: '100%',
  transition: 'transform 0.3s, box-shadow 0.3s',
  borderRadius: theme.shape.borderRadius * 2,
  overflow: 'hidden',
  boxShadow: '0 4px 6px -1px rgba(0, 0, 0, 0.1), 0 2px 4px -1px rgba(0, 0, 0, 0.06)',
  '&:hover': {
    transform: 'translateY(-5px)',
    boxShadow: '0 10px 15px -3px rgba(0, 0, 0, 0.1), 0 4px 6px -2px rgba(0, 0, 0, 0.05)',
  },
}));

const MessageItem = styled(ListItem)(({ theme, read }) => ({
  borderRadius: theme.shape.borderRadius,
  marginBottom: '0.5rem',
  backgroundColor: read ? 'transparent' : 'rgba(49, 130, 206, 0.05)',
  border: `1px solid ${read ? '#e2e8f0' : '#3182ce'}`,
  transition: 'all 0.2s ease',
  '&:hover': {
    backgroundColor: 'rgba(49, 130, 206, 0.1)',
  }
}));

const TypeChip = styled(Chip)(({ theme, type }) => {
  const colors = {
    suggestion: {
      bg: '#3182ce',
      color: 'white'
    },
    probleme: {
      bg: '#e53e3e',
      color: 'white'
    },
    question: {
      bg: '#dd6b20',
      color: 'white'
    },
    autre: {
      bg: '#718096',
      color: 'white'
    }
  };
  
  const colorSet = colors[type] || colors.autre;
  
  return {
    backgroundColor: colorSet.bg,
    color: colorSet.color,
    fontWeight: 'bold',
    '& .MuiChip-icon': {
      color: 'inherit'
    },
    boxShadow: '0 2px 4px rgba(0,0,0,0.1)',
    '&:hover': {
      boxShadow: '0 4px 6px rgba(0,0,0,0.15)',
    }
  };
});

const DashboardHeader = styled(Box)(({ theme }) => ({
  display: 'flex',
  justifyContent: 'space-between',
  alignItems: 'center',
  marginBottom: '2rem',
  paddingBottom: '1rem',
  borderBottom: '1px solid #e2e8f0',
}));

const StatusBadge = styled(Badge)({
  '& .MuiBadge-badge': {
    right: -3,
    top: 3,
    border: '2px solid white',
    padding: '0 4px',
  },
});

const FiltersContainer = styled(Box)({
  background: 'white',
  padding: '1.25rem',
  borderRadius: '0.375rem',
  boxShadow: '0 2px 6px rgba(0, 0, 0, 0.1)',
  marginBottom: '1.5rem',
  display: 'flex',
  justifyContent: 'space-between',
  alignItems: 'center',
  flexWrap: 'wrap',
  gap: '1rem',
});

// Helper functions
const getTypeIcon = (type) => {
  switch(type) {
    case 'suggestion': return <LightbulbOutlined />;
    case 'probleme': return <ErrorOutline />;
    case 'question': return <HelpOutline />;
    default: return <MoreHoriz />;
  }
};

const getTypeLabel = (type) => {
  switch(type) {
    case 'suggestion': return 'Suggestion';
    case 'probleme': return 'Problème';
    case 'question': return 'Question';
    default: return 'Autre';
  }
};

// Main component
const RecommandationsDashboard = () => {
  const theme = useTheme();
  
  // State variables
  const [recommandations, setRecommandations] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [selectedMessage, setSelectedMessage] = useState(null);
  const [filter, setFilter] = useState('all');
  const [searchTerm, setSearchTerm] = useState('');
  const [snackbarOpen, setSnackbarOpen] = useState(false);
  const [snackbarMessage, setSnackbarMessage] = useState('');
  const [snackbarSeverity, setSnackbarSeverity] = useState('success');
  const [isRefreshing, setIsRefreshing] = useState(false);
  
  // Fetch data on component mount
  useEffect(() => {
    fetchRecommandations();
  }, []);

  // Function to fetch recommendations from API
  const fetchRecommandations = async () => {
    setLoading(true);
    setError(null);
    setIsRefreshing(true);
    
    try {
      // Utiliser la fonction API pour admin-dashboard sans authentification
      const response = await getRecommandations();
      
      console.log("Réponse API:", response); // Pour déboguer
      
      // Vérifier et traiter la réponse
      if (response && response.data) {
        setRecommandations(response.data);
      } else if (response && response.results && response.data) {
        // Format alternatif possible de la réponse
        setRecommandations(response.data);
      } else {
        console.warn("Format de réponse inattendu:", response);
        // Fallback à un format probable
        setRecommandations(response || []);
      }
      
      setIsRefreshing(false);
      setLoading(false);
    } catch (err) {
      console.error('Erreur lors de la récupération des recommandations:', err);
      
      // Afficher un message d'erreur plus précis en fonction du code HTTP
      if (err.response) {
        if (err.response.status === 401) {
          setError('Accès non autorisé. Cette page est réservée aux administrateurs.');
        } else if (err.response.status === 403) {
          setError('Vous n\'avez pas les permissions nécessaires pour accéder à ces données.');
        } else {
          setError(`Erreur du serveur: ${err.response.status} - ${err.response.data?.message || 'Erreur inconnue'}`);
        }
      } else if (err.request) {
        setError('Impossible de contacter le serveur. Vérifiez votre connexion internet.');
      } else {
        setError('Impossible de charger les recommandations. Veuillez réessayer plus tard.');
      }
      
      setIsRefreshing(false);
      setLoading(false);
    }
  };

  // Function to mark a message as read
  const handleMarkAsRead = async (id) => {
    try {
      // Dans cette version simplifiée, appel API ou mise à jour locale
      await markAsRead(id);
      
      // Update local state
      setRecommandations(prev => 
        prev.map(m => 
          m.id === id || m._id === id ? { ...m, lu: true } : m
        )
      );
      
      showNotification('Message marqué comme traité', 'success');
    } catch (err) {
      console.error('Erreur lors du marquage de la recommandation comme traitée:', err);
      showNotification('Erreur lors du marquage du message comme traité', 'error');
    }
  };

  // Function to handle message click
  const handleMessageClick = (message) => {
    setSelectedMessage(message);
    
    // Mark as read if not already
    if (!message.lu) {
      handleMarkAsRead(message.id || message._id);
    }
  };

  // Function to delete a message
  const handleDeleteMessage = async (id) => {
    if (!window.confirm('Êtes-vous sûr de vouloir supprimer ce message ?')) {
      return;
    }
    
    try {
      // Appel API pour supprimer le message
      await deleteRecommandation(id);
      
      // Update local state
      setRecommandations(prev => prev.filter(m => (m.id !== id && m._id !== id)));
      
      // If the deleted message was selected, deselect it
      if (selectedMessage && (selectedMessage.id === id || selectedMessage._id === id)) {
        setSelectedMessage(null);
      }
      
      // Show success message
      showNotification('Message supprimé avec succès', 'success');
    } catch (err) {
      console.error('Erreur lors de la suppression du message:', err);
      showNotification('Impossible de supprimer le message', 'error');
    }
  };

  // Functions to handle filters and search
  const handleFilterChange = (newFilter) => {
    setFilter(newFilter);
  };

  const handleSearchChange = (event) => {
    setSearchTerm(event.target.value);
  };

  // Show notification
  const showNotification = (message, severity = 'success') => {
    setSnackbarMessage(message);
    setSnackbarSeverity(severity);
    setSnackbarOpen(true);
  };

  const handleSnackbarClose = () => {
    setSnackbarOpen(false);
  };

  // Filter recommendations
  const filteredRecommandations = recommandations
    .filter(rec => {
      // Filter by type
      if (filter !== 'all' && rec.type !== filter) {
        return false;
      }
      
      // Filter by search term
      if (searchTerm) {
        const searchLower = searchTerm.toLowerCase();
        const userFullName = rec.utilisateur ? 
          `${rec.utilisateur.prenom || ''} ${rec.utilisateur.nom || ''}`.toLowerCase() : '';
        const userEmail = rec.utilisateur ? (rec.utilisateur.email || '').toLowerCase() : '';
        
        return (
          rec.sujet.toLowerCase().includes(searchLower) ||
          rec.message.toLowerCase().includes(searchLower) ||
          userFullName.includes(searchLower) ||
          userEmail.includes(searchLower)
        );
      }
      
      return true;
    })
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));

  // Count unread messages
  const unreadCount = recommandations.filter(m => !m.lu).length;

  // Render mock data if no recommendations are available and not in error state
  if (recommandations.length === 0 && !loading && !error) {
    console.log("Aucune recommandation trouvée, utilisation de données fictives pour démonstration");
    // Définir des données de démonstration fictives
    const mockData = [
      {
        _id: '1',
        sujet: 'Retard de bus',
        message: 'Le bus de la ligne 3 est systématiquement en retard le matin. Pouvez-vous améliorer la ponctualité ?',
        type: 'probleme',
        utilisateur: {
          _id: 'user1',
          nom: 'Dupont',
          prenom: 'Jean',
          email: 'jean.dupont@example.com'
        },
        lu: false,
        createdAt: new Date(2023, 4, 15, 9, 30),
        hasAttachments: true
      },
      {
        _id: '2',
        sujet: 'Suggestion d\'amélioration',
        message: 'Il serait utile d\'avoir des écrans d\'information dans tous les bus pour connaître les prochains arrêts.',
        type: 'suggestion',
        utilisateur: {
          _id: 'user2',
          nom: 'Martin',
          prenom: 'Sophie',
          email: 'sophie.martin@example.com'
        },
        lu: true,
        createdAt: new Date(2023, 4, 14, 14, 15),
        hasAttachments: false
      },
      {
        _id: '3',
        sujet: 'Question sur les tickets',
        message: 'Est-il possible d\'acheter des tickets directement dans le bus via l\'application mobile?',
        type: 'question',
        utilisateur: {
          _id: 'user3',
          nom: 'Ahmed',
          prenom: 'Karim',
          email: 'karim.ahmed@example.com'
        },
        lu: false,
        createdAt: new Date(2023, 4, 12, 10, 45),
        hasAttachments: false
      }
    ];
    setRecommandations(mockData);
  }

  // Loading state
  if (loading && !isRefreshing) {
    return (
      <Box className="dashboard-container">
        <DashboardHeader>
          <div className="dashboard-title">
            <h1>Messages des utilisateurs</h1>
            <p>Gérez les suggestions, problèmes et questions soumis par les utilisateurs</p>
          </div>
        </DashboardHeader>
        <div className="loading-spinner"></div>
      </Box>
    );
  }

  // Error state
  if (error) {
    return (
      <Box className="dashboard-container">
        <DashboardHeader>
          <div className="dashboard-title">
            <h1>Messages des utilisateurs</h1>
            <p>Gérez les suggestions, problèmes et questions soumis par les utilisateurs</p>
          </div>
        </DashboardHeader>
        <div className="error-message">
          <ErrorOutline />
          {error}
          <Button 
            variant="contained" 
            color="primary" 
            onClick={fetchRecommandations}
            sx={{ ml: 'auto' }}
          >
            Réessayer
          </Button>
        </div>
      </Box>
    );
  }

  // Main render
  return (
    <Box className="dashboard-container">
      {/* Header */}
      <DashboardHeader>
        <div className="dashboard-title">
          <h1>Messages des utilisateurs</h1>
          <p>Gérez les suggestions, problèmes et questions soumis par les utilisateurs</p>
        </div>
      </DashboardHeader>
      
      {/* Stats Cards */}
      <Box className="stats-container">
        <Box className="stat-card">
          <Box className="stat-icon" sx={{ bgcolor: theme.palette.primary.main }}>
            <Email />
          </Box>
          <Box>
            <Typography className="stat-number">{recommandations.length}</Typography>
            <Typography className="stat-label">Total des messages</Typography>
          </Box>
        </Box>
        
        <Box className="stat-card">
          <Box className="stat-icon" sx={{ bgcolor: theme.palette.warning.main }}>
            <StatusBadge badgeContent={unreadCount} color="error">
              <Email />
            </StatusBadge>
          </Box>
          <Box>
            <Typography className="stat-number">{unreadCount}</Typography>
            <Typography className="stat-label">Messages non traités</Typography>
          </Box>
        </Box>
        
        <Box className="stat-card">
          <Box className="stat-icon" sx={{ bgcolor: theme.palette.success.main }}>
            <MarkEmailRead />
          </Box>
          <Box>
            <Typography className="stat-number">{recommandations.length - unreadCount}</Typography>
            <Typography className="stat-label">Messages traités</Typography>
          </Box>
        </Box>
        
        <Box className="stat-card">
          <Box className="stat-icon" sx={{ bgcolor: theme.palette.info.main }}>
            <LightbulbOutlined />
          </Box>
          <Box>
            <Typography className="stat-number">
              {recommandations.filter(m => m.type === 'suggestion').length}
            </Typography>
            <Typography className="stat-label">Suggestions</Typography>
          </Box>
        </Box>
      </Box>
      
      {/* Filters */}
      <FiltersContainer>
        <Box className="filters-left">
          <Box className="search-box">
            <Search className="search-icon" />
            <TextField
              placeholder="Rechercher..."
              size="small"
              value={searchTerm}
              onChange={handleSearchChange}
              fullWidth
              sx={{
                '& .MuiOutlinedInput-root': {
                  '& fieldset': {
                    borderRadius: '0.375rem',
                  },
                },
              }}
            />
          </Box>
          
          <Box className="filter-group">
            <FilterList />
            <Typography component="label" sx={{ fontWeight: 600, color: 'var(--gray-700)' }}>
              Filtrer par:
            </Typography>
            
            <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap' }}>
              <Chip 
                label="Tous" 
                onClick={() => handleFilterChange('all')}
                color={filter === 'all' ? 'primary' : 'default'}
                variant={filter === 'all' ? 'filled' : 'outlined'}
              />
              <TypeChip 
                label="Suggestions" 
                icon={<LightbulbOutlined />}
                onClick={() => handleFilterChange('suggestion')}
                type="suggestion"
                variant={filter === 'suggestion' ? 'filled' : 'outlined'}
              />
              <TypeChip 
                label="Problèmes" 
                icon={<ErrorOutline />}
                onClick={() => handleFilterChange('probleme')}
                type="probleme"
                variant={filter === 'probleme' ? 'filled' : 'outlined'}
              />
              <TypeChip 
                label="Questions"
                icon={<HelpOutline />}
                onClick={() => handleFilterChange('question')}
                type="question"
                variant={filter === 'question' ? 'filled' : 'outlined'}
              />
            </Box>
          </Box>
        </Box>
        
        <Box className="filters-right">
          <Button
            className="refresh-button"
            onClick={fetchRecommandations}
            startIcon={isRefreshing ? <CircularProgress size={20} color="inherit" /> : <Refresh className="refresh-icon" />}
            disabled={isRefreshing}
          >
            {isRefreshing ? 'Actualisation...' : 'Actualiser'}
          </Button>
        </Box>
      </FiltersContainer>
        
      {/* Message list and detail */}
      <Grid container spacing={3}>
        {/* Message list */}
        <Grid item xs={12} md={5} lg={4}>
          <StyledCard>
            <CardContent sx={{ p: 0, "&:last-child": { pb: 0 }, maxHeight: '65vh', overflow: 'auto' }}>
              <List sx={{ p: 0 }}>
                {filteredRecommandations.length === 0 ? (
                  <ListItem>
                    <ListItemText 
                      primary="Aucun message" 
                      secondary="Il n'y a pas de messages correspondant à vos critères"
                    />
                  </ListItem>
                ) : (
                  filteredRecommandations.map(message => (
                    <MessageItem 
                      key={message._id || message.id} 
                      read={message.lu}
                      onClick={() => handleMessageClick(message)}
                      selected={selectedMessage && (selectedMessage._id === (message._id || message.id) || selectedMessage.id === (message._id || message.id))}
                      sx={{ cursor: 'pointer' }}
                    >
                      <ListItemAvatar>
                        <Badge 
                          variant="dot" 
                          color="error" 
                          invisible={message.lu}
                          overlap="circular"
                          anchorOrigin={{
                            vertical: 'top',
                            horizontal: 'right',
                          }}
                        >
                          <Avatar sx={{ bgcolor: 'var(--primary-light)' }}>
                            {message.utilisateur && message.utilisateur.prenom ? message.utilisateur.prenom[0] : '?'}
                            {message.utilisateur && message.utilisateur.nom ? message.utilisateur.nom[0] : '?'}
                          </Avatar>
                        </Badge>
                      </ListItemAvatar>
                      <ListItemText
                        primary={
                          <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                            <Typography 
                              variant="subtitle1" 
                              fontWeight={message.lu ? 'normal' : 'bold'}
                              noWrap
                              sx={{ maxWidth: '70%' }}
                            >
                              {message.sujet}
                              {message.hasAttachments && (
                                <AttachFile 
                                  fontSize="small" 
                                  sx={{ ml: 0.5, verticalAlign: 'middle', opacity: 0.7 }} 
                                />
                              )}
                            </Typography>
                            <Typography variant="caption" color="text.secondary">
                              {format(new Date(message.createdAt), 'dd MMM', { locale: fr })}
                            </Typography>
                          </Box>
                        }
                        secondary={
                          <Box>
                            {message.utilisateur && (
                              <Typography 
                                variant="body2" 
                                color="text.secondary" 
                                noWrap
                              >
                                {message.utilisateur.prenom || ''} {message.utilisateur.nom || ''}
                              </Typography>
                            )}
                            <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mt: 0.5 }}>
                              <Typography 
                                variant="body2" 
                                color="text.secondary" 
                                noWrap
                                sx={{ maxWidth: '70%' }}
                              >
                                {message.message.substring(0, 30)}...
                              </Typography>
                              <TypeChip 
                                label={getTypeLabel(message.type)} 
                                icon={getTypeIcon(message.type)}
                                type={message.type}
                                size="small"
                              />
                            </Box>
                          </Box>
                        }
                      />
                    </MessageItem>
                  ))
                )}
              </List>
            </CardContent>
          </StyledCard>
        </Grid>
        
        {/* Message detail */}
        <Grid item xs={12} md={7} lg={8}>
          <StyledCard>
            <CardContent sx={{ minHeight: '65vh' }}>
              {selectedMessage ? (
                <>
                  <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', mb: 2 }}>
                    <Box>
                      <Typography variant="h6" fontWeight="bold">
                        {selectedMessage.sujet}
                        {selectedMessage.hasAttachments && (
                          <Tooltip title="Ce message contient des pièces jointes">
                            <AttachFile 
                              fontSize="small" 
                              sx={{ ml: 1, verticalAlign: 'middle' }} 
                            />
                          </Tooltip>
                        )}
                      </Typography>
                      {selectedMessage.utilisateur && (
                        <Box sx={{ display: 'flex', alignItems: 'center', mt: 1 }}>
                          <Avatar sx={{ width: 32, height: 32, mr: 1, bgcolor: 'var(--primary-light)' }}>
                            {selectedMessage.utilisateur.prenom ? selectedMessage.utilisateur.prenom[0] : '?'}
                            {selectedMessage.utilisateur.nom ? selectedMessage.utilisateur.nom[0] : '?'}
                          </Avatar>
                          <Typography variant="body2">
                            {selectedMessage.utilisateur.prenom || ''} {selectedMessage.utilisateur.nom || ''} 
                            {selectedMessage.utilisateur.email ? ` (${selectedMessage.utilisateur.email})` : ''}
                          </Typography>
                        </Box>
                      )}
                      <Typography variant="caption" color="text.secondary" sx={{ mt: 0.5, display: 'block' }}>
                        Reçu le {format(new Date(selectedMessage.createdAt), 'dd MMMM yyyy à HH:mm', { locale: fr })}
                      </Typography>
                    </Box>
                    
                    <Box>
                      <TypeChip 
                        label={getTypeLabel(selectedMessage.type)} 
                        icon={getTypeIcon(selectedMessage.type)}
                        type={selectedMessage.type}
                      />
                    </Box>
                  </Box>
                  
                  <Divider sx={{ my: 2 }} />
                  
                  <Paper 
                    elevation={0} 
                    sx={{ 
                      p: 3, 
                      mb: 3, 
                      backgroundColor: 'var(--gray-100)', 
                      borderRadius: '0.5rem',
                      border: '1px solid var(--gray-300)',
                      maxHeight: '40vh',
                      overflow: 'auto'
                    }}
                  >
                    <Typography variant="body1" sx={{ whiteSpace: 'pre-line' }}>
                      {selectedMessage.message}
                    </Typography>
                  </Paper>
                  
                  {selectedMessage.hasAttachments && (
                    <Box sx={{ mb: 3 }}>
                      <Typography variant="subtitle2" gutterBottom>
                        Pièces jointes:
                      </Typography>
                      <Button 
                        variant="outlined" 
                        startIcon={<AttachFile />}
                        size="small"
                        onClick={() => {
                          showNotification('Affichage des pièces jointes...', 'info');
                        }}
                      >
                        Voir les pièces jointes
                      </Button>
                    </Box>
                  )}
                  
                  {/* BOUTONS SUPPRIMER ET TRAITÉ */}
                  <Box sx={{ display: 'flex', justifyContent: 'flex-end', gap: 2, mt: 4 }}>
                    <Button
                      variant="outlined"
                      sx={{ 
                        color: '#f44336',
                        borderColor: '#f44336',
                        borderRadius: '0.25rem',
                        fontWeight: 'bold',
                        textTransform: 'uppercase',
                        padding: '0.5rem 1rem',
                        transition: 'all 0.2s ease',
                        '&:hover': {
                          backgroundColor: '#fff5f5',
                          borderColor: '#e53e3e'
                        }
                      }}
                      onClick={() => handleDeleteMessage(selectedMessage._id || selectedMessage.id)}
                    >
                      Supprimer
                    </Button>
                    <Button
                      variant="contained"
                      sx={{ 
                        backgroundColor: selectedMessage.lu ? '#e2e8f0' : '#2196f3',
                        color: selectedMessage.lu ? '#718096' : 'white',
                        borderRadius: '0.25rem',
                        fontWeight: 'bold',
                        textTransform: 'uppercase',
                        padding: '0.5rem 1rem',
                        transition: 'all 0.2s ease',
                        '&:hover': {
                          backgroundColor: selectedMessage.lu ? '#e2e8f0' : '#1976d2'
                        }
                      }}
                      onClick={() => handleMarkAsRead(selectedMessage._id || selectedMessage.id)}
                      disabled={selectedMessage.lu}
                    >
                      Traité
                    </Button>
                  </Box>
                </>
              ) : (
                <Box sx={{ 
                  display: 'flex', 
                  flexDirection: 'column', 
                  alignItems: 'center', 
                  justifyContent: 'center',
                  height: '100%'
                }}>
                  <Email sx={{ fontSize: 60, color: 'var(--gray-500)', mb: 2 }} />
                  <Typography variant="h6" color="var(--gray-600)">
                    Sélectionnez un message pour voir les détails
                  </Typography>
                  <Typography variant="body1" color="var(--gray-500)" align="center" sx={{ maxWidth: '400px', mt: 2 }}>
                    Consultez et gérez les suggestions, problèmes et questions soumis par les utilisateurs
                  </Typography>
                </Box>
              )}
            </CardContent>
          </StyledCard>
        </Grid>
      </Grid>
      
      {/* Snackbar for notifications */}
      <Snackbar
        open={snackbarOpen}
        autoHideDuration={4000}
        onClose={handleSnackbarClose}
      >
        <Alert 
          severity={snackbarSeverity} 
          onClose={handleSnackbarClose}
          sx={{ width: '100%', boxShadow: '0 4px 12px rgba(0, 0, 0, 0.15)' }}
        >
          {snackbarMessage}
        </Alert>
      </Snackbar>
    </Box>
  );
};

export default RecommandationsDashboard;