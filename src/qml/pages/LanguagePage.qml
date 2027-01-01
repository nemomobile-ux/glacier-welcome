/****************************************************************************************
**
** Copyright (C) 2026 Sergey Chupligin <mail@neochapay.ru>
** All rights reserved.
**
** You may use this file under the terms of BSD license as follows:
**
** Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are met:
**     * Redistributions of source code must retain the above copyright
**       notice, this list of conditions and the following disclaimer.
**     * Redistributions in binary form must reproduce the above copyright
**       notice, this list of conditions and the following disclaimer in the
**       documentation and/or other materials provided with the distribution.
**     * Neither the name of the author nor the
**       names of its contributors may be used to endorse or promote products
**       derived from this software without specific prior written permission.
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
** ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
** WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
** DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR
** ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
** (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
** LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
** ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
** SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
**
****************************************************************************************/

import QtQuick
import QtQuick.Controls

import Nemo
import Nemo.Controls

Page {
    id: languagePage

    headerTools: HeaderToolsLayout {
        id: tools
        title: qsTr("Language")
    }

    // locale chooses the translation of the wizard, system the language of the system
    ListModel {
        id: languageModel
        ListElement { name: "English"; locale: "en"; system: "en_US" }
        ListElement { name: "中文 (简体)"; locale: "zh_CN"; system: "zh_CN" }
        ListElement { name: "हिन्दी"; locale: "hi"; system: "hi_IN" }
        ListElement { name: "Español"; locale: "es"; system: "es_ES" }
        ListElement { name: "Français"; locale: "fr"; system: "fr_FR" }
        ListElement { name: "العربية"; locale: "ar"; system: "ar_EG" }
        ListElement { name: "বাংলা"; locale: "bn"; system: "bn_BD" }
        ListElement { name: "Português (Brasil)"; locale: "pt_BR"; system: "pt_BR" }
        ListElement { name: "Русский"; locale: "ru"; system: "ru_RU" }
        ListElement { name: "日本語"; locale: "ja"; system: "ja_JP" }
        ListElement { name: "Deutsch"; locale: "de"; system: "de_DE" }
        ListElement { name: "한국어"; locale: "ko"; system: "ko_KR" }
        ListElement { name: "Italiano"; locale: "it"; system: "it_IT" }
        ListElement { name: "Türkçe"; locale: "tr"; system: "tr_TR" }
        ListElement { name: "Tiếng Việt"; locale: "vi"; system: "vi_VN" }
        ListElement { name: "Polski"; locale: "pl"; system: "pl_PL" }
        ListElement { name: "Українська"; locale: "uk"; system: "uk_UA" }
        ListElement { name: "Nederlands"; locale: "nl"; system: "nl_NL" }
        ListElement { name: "ไทย"; locale: "th"; system: "th_TH" }
        ListElement { name: "Bahasa Indonesia"; locale: "id"; system: "id_ID" }
    }

    ListView {
        id: languageList
        anchors.fill: parent
        clip: true
        model: languageModel
        section.property: ""

        delegate: ListViewItemWithActions {
            label: model.name
            showNext: false
            iconVisible: false

            onClicked: {
                setupController.setLanguage(model.system)
                welcome.setLanguage(model.locale)
                root.pageStack.replace(Qt.resolvedUrl("NetworkPage.qml"))
            }
        }
    }
}
