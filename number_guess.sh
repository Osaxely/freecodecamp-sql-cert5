#!/bin/bash

PSQL="psql --username=freecodecamp --dbname=number_guess --tuples-only --no-align --quiet -c"
SECRET_NUMBER=$((1 + $RANDOM % 1000))

echo "Enter your username:"
read USERNAME_INPUT

FIRST_TIME=false

# Try to get user data from the entered username.
USER_DATA="$($PSQL "SELECT users.user_id,username,COUNT(games.game_id),MIN(games.number_of_guesses) FROM users LEFT JOIN games USING(user_id) WHERE username = '$USERNAME_INPUT' GROUP BY users.user_id,username;")"
IFS='|' read USER_ID USERNAME GAMES_COUNT BEST_GAME <<< "$USER_DATA"
if [[ -z $USER_DATA ]]
then
  echo "Welcome, $USERNAME_INPUT! It looks like this is your first time here."
  FIRST_TIME=true
else
  echo "Welcome back, $USERNAME! You have played $GAMES_COUNT games, and your best game took $BEST_GAME guesses."
fi

echo "Guess the secret number between 1 and 1000:"

WAS_GUESSED=false
GUESSES_COUNT=1

# This part of the code handles the logic for input verification.
until [ $WAS_GUESSED = true ]
do
  read GUESS
  if [[ ! $GUESS =~ ^[0-9]+$ ]]
  then
    echo "That is not an integer, guess again:"
    (( GUESSES_COUNT++ ))
  elif [[ $GUESS < $SECRET_NUMBER ]]
  then
    echo "It's higher than that, guess again:"
    (( GUESSES_COUNT++ ))
  elif [[ $GUESS > $SECRET_NUMBER ]]
  then
    echo "It's lower than that, guess again:"
    (( GUESSES_COUNT++ ))
  else
    echo "You guessed it in $GUESSES_COUNT tries. The secret number was $SECRET_NUMBER. Nice job!"
    WAS_GUESSED=true
  fi
done

# Add user to database if it is the first time playing.
if [[ $FIRST_TIME == true ]]
then
  USER_ID="$($PSQL "INSERT INTO users(username) VALUES('$USERNAME_INPUT') RETURNING user_id;")"
  if [[ -z $USER_ID ]]
  then
    echo "Could not add $USERNAME_INPUT to database. Exiting."
    exit
  fi
fi

$PSQL "INSERT INTO games(user_id,number_of_guesses) VALUES($USER_ID,$GUESSES_COUNT);"
