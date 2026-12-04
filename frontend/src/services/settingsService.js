import api from './api';

const settingsService = {
  get: async () => {
    const response = await api.get('/settings');
    return response.data;
  },

  update: async (data) => {
    const response = await api.put('/settings', data);
    return response.data;
  },

  updateProfile: async (data) => {
    if (data instanceof FormData) {
      if (!data.has('_method')) {
        data.append('_method', 'PUT');
      }
      const response = await api.post('/profile', data);
      return response.data;
    }
    const response = await api.put('/profile', data);
    return response.data;
  },

  changePassword: async (data) => {
    const response = await api.put('/profile/password', data);
    return response.data;
  },
};

export default settingsService;
