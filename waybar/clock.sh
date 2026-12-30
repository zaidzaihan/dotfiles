#!/bin/bash
# Bar clock: "SUN  06 DEC  ◆  09:52 pm" with pango typography; tooltip = month calendar.
export LC_TIME=en_US.UTF-8
while :; do
    acc=$(sed -n 's/^@define-color color4 \(#[0-9a-fA-F]*\);/\1/p' ~/.cache/wal/colors-waybar.css)
    acc=${acc:-#89b4fa}
    day=$(date +'%^a'); dm=$(date +'%d %^b'); hm=$(date +'%I:%M'); ap=$(date +'%P')
    cal=$(cal --color=never | sed "s/&/\&amp;/g; s/</\&lt;/g" | sed -E "s/(^| )($(date +%-d))( |$)/\1<span color='$acc'><b>\2<\/b><\/span>\3/" | sed ':a;N;$!ba;s/\n/\\n/g')
    printf '{"text":"%s","tooltip":"%s"}\n' \
      "<span alpha='55%' size='9pt' letter_spacing='2400'>${day}</span>  <span alpha='80%' size='9pt' letter_spacing='1600'>${dm}</span>   <span color='${acc}' size='7pt'>◆</span>   <span weight='800' size='12.5pt' letter_spacing='600'>${hm}</span><span color='${acc}' weight='700' size='8pt' rise='3pt'> ${ap}</span>" \
      "<tt>${cal}</tt>"
    sleep $((60 - $(date +%-S)))
done
