#!/bin/bash

hour=$(date +%H)
minute=$(date +%M)

# 🌌 Midnight quotes (calm + memes)
midnight_quotes=(
  "🌙 Go to sleep before your brain finds something to worry about."
  "😴 3AM thoughts? No thanks. See you in the morning."
  "�️ Sleep > scrolling. Your future self will thank you."
  "🌑 Remember: tomorrow you'll regret staying up right now."
  "� The bed is calling. Don't be that guy."
  "� Rest is not laziness. It's refueling for the grind."
)

# ☀️ Morning quotes (soft motivation)
morning_quotes=(
  "☀️ Another day, another chance to be less of a mess."
  "⚡ First coffee > second thoughts. Go!"
  "💪 Your competitors are still sleeping. Keep the edge."
  "🎯 Plot twist: this could be the day you actually win."
  "🌅 New day, new game. Same grind though."
  "� You didn't wake up just to exist. Do something."
)

# 🌞 Afternoon quotes (grind mindset)
afternoon_quotes=(
  "🔋 Lunch break > doomscrolling. Feed yourself."
  "💻 Small wins are still wins. Stack 'em up."
  "⏰ 3-6 hours left in the day. Make it count."
  "🎯 Procrastination is expensive. So is staying lazy."
  "☕ Tired? That's the sign you're doing it right."
)

# 🌙 Evening quotes (reflection & chill vibes)
evening_quotes=(
  "🌒 Wrap up the day. Done is better than perfect."
  "🎧 Chill music > overthinking about tomorrow."
  "✅ You survived another day. That's a win."
  "� Review the day. What went right? What didn't?"
  "🌌 Reflect, relax, repeat. Welcome to the cycle."
)

# � Daily motivation quotes
daily_quotes=(
  "🎯 Consistency beats motivation. Keep showing up."
  "� Money loves effort. The grind never stops."
  "� Your mind is your biggest asset. Sharpen it."
  "🚀 Quit later. Grind now. Celebrate after."
  "⚡ Tired is temporary. Quitting is permanent."
  "🔥 Comparison is the thief of joy and progress."
)

# 🥤 Reminder & Meme quotes
water_quotes=(
  "💧 Drink water. Seriously. Do it now."
  "🥤 Hydration is underrated. Your brain needs it."
  "🚰 Pause. Sip. Resume. Repeat."
  "😂 Me pretending to drink water: I got this."
  "💪 Water is the OG performance enhancer."
)

# Pick random from array
pick_random() {
  arr=("$@")
  echo "${arr[RANDOM % ${#arr[@]}]}"
}

# Get a random motivational quote or meme
get_random_message() {
    messages=(
        "💻 Stack overflow says: just turn it off and on again."
        "🐛 It's not a bug, it's a feature. (Definitely a bug.)"
        "⚠️ I'm not lazy, I'm in power-saving mode."
        "🎲 Debugging code at 3AM = gambling addiction."
        "☕ Duct tape and coffee. The two pillars of dev life."
        "😴 Sleep is overrated. Code is life."
        "🚀 Shipping broken code feels like freedom."
        "📈 The only way is up. (Until the crash.)"
    )
    echo "${messages[RANDOM % ${#messages[@]}]}"
}

# Select time-based quote
if [ "$hour" -ge 0 ] && [ "$hour" -lt 5 ]; then
    msg=$(pick_random "${midnight_quotes[@]}")
elif [ "$hour" -lt 12 ]; then
    msg=$(pick_random "${morning_quotes[@]}")
elif [ "$hour" -ge 18 ]; then
    msg=$(pick_random "${evening_quotes[@]}")
else
    msg=$(pick_random "${afternoon_quotes[@]}")
fi

# Add daily quote (10% chance)
if [ $((RANDOM % 10)) -eq 0 ]; then
    daily=$(pick_random "${daily_quotes[@]}")
    msg="$msg | $daily"
fi

# Add water reminder (5% chance)
if [ $((RANDOM % 20)) -eq 0 ]; then
    water=$(pick_random "${water_quotes[@]}")
    msg="$msg | $water"
fi

# Show random meme every hour at :00
if [ "$minute" -eq "00" ]; then
    meme=$(get_random_message)
    msg="$msg | $meme"
fi

echo "$msg"
