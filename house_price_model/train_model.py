import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler, LabelEncoder
from sklearn.ensemble import RandomForestRegressor
import tensorflow as tf
import pickle

# Create sample dataset (replace this with your actual dataset)
def create_sample_data():
    np.random.seed(42)
    n_samples = 1000
    
    locations = ['Urban', 'Suburban', 'Rural', 'City Center', 'Waterfront']
    property_types = ['Apartment', 'Independent House', 'Villa', 'Townhouse']
    conditions = ['Excellent', 'Good', 'Fair', 'Needs Renovation']
    
    data = {
        'location': np.random.choice(locations, n_samples),
        'property_type': np.random.choice(property_types, n_samples),
        'bedrooms': np.random.randint(1, 6, n_samples),
        'property_size': np.random.uniform(500, 10000, n_samples),
        'property_age': np.random.uniform(0, 50, n_samples),
        'condition': np.random.choice(conditions, n_samples),
    }
    
    # Calculate price based on features (simplified model)
    base_price = 2000000
    location_multiplier = {'Urban': 1.5, 'Suburban': 1.2, 'Rural': 1.0, 'City Center': 2.0, 'Waterfront': 2.5}
    type_multiplier = {'Apartment': 1.0, 'Independent House': 1.3, 'Villa': 1.8, 'Townhouse': 1.4}
    condition_multiplier = {'Excellent': 1.3, 'Good': 1.1, 'Fair': 0.9, 'Needs Renovation': 0.7}
    
    prices = []
    for i in range(n_samples):
        price = base_price
        price *= location_multiplier[data['location'][i]]
        price *= type_multiplier[data['property_type'][i]]
        price *= (data['property_size'][i] / 1000)
        price *= (1 - (data['property_age'][i] * 0.01))
        price *= condition_multiplier[data['condition'][i]]
        # Add some random noise
        price *= np.random.uniform(0.9, 1.1)
        prices.append(price)
    
    data['price'] = prices
    return pd.DataFrame(data)

# Prepare the data
def prepare_data():
    df = create_sample_data()
    
    # Convert categorical variables
    le_location = LabelEncoder()
    le_property_type = LabelEncoder()
    le_condition = LabelEncoder()
    
    df['location_encoded'] = le_location.fit_transform(df['location'])
    df['property_type_encoded'] = le_property_type.fit_transform(df['property_type'])
    df['condition_encoded'] = le_condition.fit_transform(df['condition'])
    
    # Save encoders for later use
    encoders = {
        'location': le_location,
        'property_type': le_property_type,
        'condition': le_condition
    }
    with open('encoders.pkl', 'wb') as f:
        pickle.dump(encoders, f)
    
    # Prepare features and target
    X = df[['location_encoded', 'property_type_encoded', 'bedrooms', 
            'property_size', 'property_age', 'condition_encoded']]
    y = df['price']
    
    # Split the data
    X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42)
    
    # Scale the features
    scaler = StandardScaler()
    X_train_scaled = scaler.fit_transform(X_train)
    X_test_scaled = scaler.transform(X_test)
    
    # Save scaler for later use
    with open('scaler.pkl', 'wb') as f:
        pickle.dump(scaler, f)
    
    return X_train_scaled, X_test_scaled, y_train, y_test

# Train and convert model
def train_and_convert_model():
    X_train_scaled, X_test_scaled, y_train, y_test = prepare_data()
    
    # Train Random Forest model
    rf_model = RandomForestRegressor(n_estimators=100, random_state=42)
    rf_model.fit(X_train_scaled, y_train)
    
    # Convert to TensorFlow model
    tf_model = tf.keras.Sequential([
        tf.keras.layers.Dense(64, activation='relu', input_shape=(6,)),
        tf.keras.layers.Dense(32, activation='relu'),
        tf.keras.layers.Dense(1)
    ])
    
    # Compile and train the model
    tf_model.compile(optimizer='adam', loss='mse')
    tf_model.fit(X_train_scaled, y_train, epochs=50, batch_size=32, verbose=1)
    
    # Convert to TFLite
    converter = tf.lite.TFLiteConverter.from_keras_model(tf_model)
    tflite_model = converter.convert()
    
    # Save the model
    with open('house_price_model.tflite', 'wb') as f:
        f.write(tflite_model)

if __name__ == "__main__":
    train_and_convert_model() 