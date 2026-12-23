import React from 'react';
import { IconButton } from '@mui/material';
import { Settings as SettingsIcon } from '@mui/icons-material';

const Configurator = () => {
  return (
    <div className="fixed bottom-8 right-8 z-30">
      <IconButton className="bg-brand-500 text-white shadow-lg hover:bg-brand-600">
        <SettingsIcon />
      </IconButton>
    </div>
  );
};

export default Configurator;